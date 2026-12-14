# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class UpdateOfferSurvey < Decidim::Command

          def initialize(form, offer, survey)
            @form = form
            @offer = offer
            @survey = survey
            @questionnaire = @survey.questionnaire
          end

          def call
            return broadcast(:invalid) if @form.invalid?
            return broadcast(:invalid) unless @questionnaire.questions_editable?

            published_before = @questionnaire.published?

            Decidim.traceability.perform_action!(:update, @survey, @form.current_user, extra_log_attributes) do
              transaction do
                update_survey_positions_assignment
                update_survey_task_teams_assignment
                update_survey_tags_assignment
                update_survey!
                update_questionnaire!
                update_questionnaire_questions
                delete_answers unless @questionnaire.published?
              end
            end

            notify_users if @questionnaire.published? && !published_before

            broadcast(:ok, @offer)
          end

          private

          def attributes
            {
              metadata: {
                survey_type: @form.survey_type
              }
            }
          end

          def delete_answers
            @questionnaire.responses.destroy_all
          end

          def notify_users
            # IMPORTANT: Use offer as resource (not survey) to avoid cascade deletion
            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.offers.new_offer_survey",
              event_class: Decidim::Volunteering::Offers::Admin::Offers::NewOfferSurveyEvent,
              resource: @offer,
              affected_users: users,
              extra: {
                survey_id: @survey.id,
                survey_title: @survey.questionnaire.title,
                offer_title: @offer.title
              },
              force_send: true
            )
          end

          def update_survey!
            @survey.assign_attributes(attributes)
            @survey.save! if @survey.valid?
          end

          def update_survey_positions_assignment
            if @form.target_group_all_checked?
              @survey.offer_survey_positions = []
              return
            end
            @survey.offer_survey_positions = @form.positions.compact_blank.map do |position_id|
              Decidim::Volunteering::Offers::OfferSurveyPosition.new(offer_survey: @survey, decidim_volunteering_offer_position_id: position_id)
            end
          end

          def update_survey_task_teams_assignment
            if @form.target_group_all_checked?
              @survey.offer_survey_task_teams = []
              return
            end
            @survey.offer_survey_task_teams = @form.task_teams.compact_blank.map do |task_team_id|
              Decidim::Volunteering::Offers::OfferSurveyTaskTeam.new(offer_survey: @survey, decidim_volunteering_offer_task_team_id: task_team_id)
            end
          end

          def update_survey_tags_assignment
            if @form.target_group_all_checked?
              @survey.offer_survey_tags = []
              return
            end
            @survey.offer_survey_tags = @form.offer_tag_ids.compact_blank.map do |tag_id|
              Decidim::Volunteering::Offers::OfferSurveyTag.new(offer_survey: @survey, decidim_volunteering_offer_tag_id: tag_id)
            end
          end

          def update_questionnaire!
            @survey.questionnaire.assign_attributes(
              title: @form.title,
              published_at: (Time.zone.now if @form.published?),
              questionnaire_for: @survey
            )
            @questionnaire.save! if @questionnaire.valid?
          end

          def update_questionnaire_questions
            @form.questionnaire.questions.each do |form_question|
                update_questionnaire_question(form_question)
            end
          end

          def update_question_extended(question)
            attributes = {
              min_characters: 0
            }

            question.question_extended.update!(attributes)
          end

          def update_questionnaire_question(form_question)
            @length = 300
            if form_question.question_type == "long_response"
              @length = 2000
            end
            question_attributes = {
              body: form_question.body,
              description: form_question.description,
              position: form_question.position,
              mandatory: form_question.mandatory,
              question_type: form_question.question_type,
              max_choices: form_question.max_choices,
              max_characters: @length
            }

            update_nested_model(form_question, question_attributes, @questionnaire.questions) do |question|

              update_question_extended(question)

              form_question.response_options.each do |form_answer_option|
                answer_option_attributes = {
                  body: form_answer_option.body,
                  free_text: form_answer_option.free_text
                }

                update_nested_model(form_answer_option, answer_option_attributes, question.response_options)
              end

              form_question.display_conditions.each do |form_display_condition|
                type = form_display_condition.condition_type

                display_condition_attributes = {
                  condition_question: form_display_condition.condition_question,
                  condition_type: form_display_condition.condition_type,
                  condition_value: type == "match" ? form_display_condition.condition_value : nil,
                  response_option: %w(equal not_equal).include?(type) ? form_display_condition.response_option : nil,
                  mandatory: form_display_condition.mandatory
                }

                next if form_display_condition.deleted? && form_display_condition.id.blank?

                update_nested_model(form_display_condition, display_condition_attributes, question.display_conditions)
              end

              form_question.matrix_rows_by_position.each_with_index do |form_matrix_row, idx|
                matrix_row_attributes = {
                  body: form_matrix_row.body,
                  position: form_matrix_row.position || idx
                }

                update_nested_model(form_matrix_row, matrix_row_attributes, question.matrix_rows)
              end
            end
          end

          def update_nested_model(form, attributes, parent_association)
            record = parent_association.find_by(id: form.id) || parent_association.build(attributes)

            yield record if block_given?

            if record.persisted?
              if form.deleted?
                record.destroy!
              else
                record.update!(attributes)
              end
            else
              record.save!
            end
          end

          def users
            Decidim::Volunteering::Offers::Admin::OfferSurveyRecipientsQuery.for(@survey)
          end

          def extra_log_attributes
            {
              offer: {
                id: @offer.id,
                title: @offer.title
              }
            }
          end
        end
      end
    end
  end
end
