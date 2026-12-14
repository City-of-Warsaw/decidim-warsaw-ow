# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class DuplicateOfferSurvey < Decidim::Command

          def initialize(form, survey)
            @form = form
            @survey = survey
            @offer = survey.offer
          end

          def call
            clone_survey!
            clone_questionnaire
            clone_questionnaire_questions
            if @survey.decidim_volunteering_offer_id == @form.decidim_volunteering_offer_id
              clone_survey_positions
              clone_survey_task_teams
              clone_survey_tags
            end

            broadcast(:ok, @cloned_survey)
          end

          private

          def clone_survey!
            @cloned_survey = Decidim::Volunteering::Offers::OfferSurvey.new(survey_attributes)
          end

          def clone_questionnaire
            @cloned_questionnaire = Decidim::Forms::Questionnaire.new(
              title: @survey.questionnaire.title,
              published_at: nil,
              questionnaire_for: @cloned_survey
            )
            Decidim.traceability.perform_action!(:clone, Decidim::Volunteering::Offers::OfferSurvey, current_user, extra_log_attributes) do
              @cloned_questionnaire.save!
              @cloned_questionnaire
            end
          end

          def clone_questionnaire_questions
            @survey.questionnaire.questions.each do |question|
              @cloned_question = Decidim::Forms::Question.new(question.attributes.except("id", "created_at", "updated_at"))
              @cloned_question.response_options = question.response_options.map { |answer_option| Decidim::Forms::ResponseOption.new(body: answer_option.body, free_text: answer_option.free_text, question: @cloned_question) }
              @cloned_question.min_characters = question.min_characters
              @cloned_question.questionnaire = @cloned_questionnaire
              @cloned_question.save!
            end
          end

          def clone_survey_positions
            @cloned_survey.positions = @survey.positions
          end

          def clone_survey_task_teams
            @cloned_survey.task_teams = @survey.task_teams
          end

          def clone_survey_tags
            @cloned_survey.offer_tags = @survey.offer_tags
          end

          def survey_attributes
            {
              metadata: @survey.metadata,
              decidim_volunteering_offer_id: @form.decidim_volunteering_offer_id,
              user: @form.current_user,
              organization: @form.current_organization
            }
          end

          def extra_log_attributes
            {
              offer: {
                id: @offer.id,
                title: @offer.title
              },
            }
          end
        end
      end
    end
  end
end
