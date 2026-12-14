# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class CreateOfferSurvey < Decidim::Command

          def initialize(form, offer)
            @form = form
            @offer = offer
          end

          def call
            return broadcast(:invalid) if @form.invalid?

            transaction do
              create_survey
              if @form.target_group_narrow_checked?
                create_survey_positions
                create_survey_task_teams
                create_survey_tags
              end
              create_questionnaire!
              if @questionnaire.questions_editable?
                update_questionnaire_questions
                delete_answers unless @questionnaire.published?
              end

              notify_users if @questionnaire.published?
            end

            broadcast(:ok, @offer)
          end

          private

          def attributes
            {
              metadata: {
                survey_type: @form.survey_type
              },
              offer:,
              user: @form.current_user,
              organization: @form.current_organization,
            }
          end

          def create_survey
            @survey = Decidim.traceability.create!(Decidim::Volunteering::Offers::OfferSurvey, @form.current_user, attributes, extra_log_attributes)
          end

          def create_survey_positions
            @survey.positions = Decidim::Volunteering::Position.where(id: @form.positions.compact_blank) if @form.positions.present?
          end

          def create_survey_task_teams
            @survey.task_teams = Decidim::Volunteering::Offers::OfferTaskTeam.where(id: @form.task_teams.compact_blank) if @form.task_teams.present?
          end

          def create_survey_tags
            @survey.offer_tags = Decidim::Volunteering::Offers::OfferTag.where(id: @form.offer_tag_ids.compact_blank) if @form.offer_tag_ids.present?
          end

          def create_questionnaire!
            @questionnaire = Decidim::Forms::Questionnaire.new(
              title: @form.title,
              published_at: (Time.zone.now if @form.published?),
              questionnaire_for: @survey
            )
            @questionnaire.save!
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

          def users
            Decidim::Volunteering::Offers::Admin::OfferSurveyRecipientsQuery.for(@survey)
          end

          def update_questionnaire_questions
            @form.questionnaire.questions.each do |form_question|
                update_questionnaire_question(form_question)
            end
          end

          def update_question_extended(form, question)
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

              update_question_extended(form_question, question)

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
