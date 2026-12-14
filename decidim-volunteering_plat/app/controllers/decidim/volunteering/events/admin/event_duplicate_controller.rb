# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        class EventDuplicateController < ApplicationController
          layout "decidim/admin/events"

          include Decidim::Forms::Admin::Concerns::HasQuestionnaire
          include EventsBreadcrumbs

          helper Decidim::Forms::Extended::Admin::FormHelper
          helper Decidim::VolunteeringPlat::TagsHelper
          helper_method :blank_event_sponsorship, :event, :questionnaire, :questions_limit

          def questions_limit = Decidim::Volunteering::Event::QUESTIONS_LIMIT

          def new
            enforce_permission_to(:create, :volunteering_events, event: event)
            @form = form(Decidim::Volunteering::Events::Admin::EventForm).from_model(event)
            @questionnaire_form = initialize_questionnaire
          end

          def create
            enforce_permission_to(:create, :volunteering_events, event: event)
            @form = form(Decidim::Volunteering::Events::Admin::EventForm).from_params(params)
            
            # For cloning questionnaire:
            # - On GET: load from original event's questionnaire (in new action)
            # - On POST: use params (same as update action) - from_params handles merging automatically
            @questionnaire_form = if params[:event].present?
                                    # POST: User submitted - use params (like in update action)
                                    form(Decidim::Forms::Admin::QuestionnaireForm).from_params(params)
                                  elsif event.questionnaire.present?
                                    # GET: Load from original (this shouldn't happen in create, but for safety)
                                    questionnaire_params = questionnaire_to_params(event.questionnaire)
                                    form(Decidim::Forms::Admin::QuestionnaireForm).from_params(questionnaire_params)
                                  else
                                    # No questionnaire
                                    form(Decidim::Forms::Admin::QuestionnaireForm).instance
                                  end
            
            CloneEvent.call(@form, @questionnaire_form, event, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("events.create.success", scope: "decidim.admin")
                redirect_to events_path
              end

              on(:invalid) do
                flash[:alert] = I18n.t("events.create.error", scope: "decidim.admin")
                render :new
              end
            end
          end

          private

          def response_options_url(params)
            nil
          end

          def questionnaire
            # For the new and create actions (including validation errors),
            # return a new questionnaire without answers
            # so that questions_editable? returns true in the view
            if action_name == "new" || action_name == "create"
              @new_questionnaire ||= Decidim::Forms::Questionnaire.new
            else
              @questionnaire ||= event&.questionnaire || Decidim::Forms::Questionnaire.new
            end
          end

          def event
            @event ||= Decidim::Volunteering::Event.find(params[:event_id])
          end

          def blank_event_sponsorship
            @blank_event_sponsorship ||= Decidim::Volunteering::Events::Admin::EventSponsorshipForm.new
          end

          def initialize_questionnaire
            # For cloning, create a new questionnaire form with copied data from original
            # Create form from params to get a detached copy of questionnaire data
            # which could be locked if the original event was published
            return form(Decidim::Forms::Admin::QuestionnaireForm).instance unless event.questionnaire

            questionnaire_params = questionnaire_to_params(event.questionnaire)
            form(Decidim::Forms::Admin::QuestionnaireForm).from_params(questionnaire_params)
          end

          def questionnaire_to_params(questionnaire)
            return {} unless questionnaire

            {
              questionnaire: {
                title: questionnaire.title,
                description: questionnaire.description,
                tos: questionnaire.tos,
                questions: questionnaire.questions.map do |question|
                  question_params = {
                    body: question.body,
                    description: question.description,
                    position: question.position,
                    mandatory: question.mandatory,
                    question_type: question.question_type,
                    max_choices: question.max_choices,
                    max_characters: question.max_characters
                  }

                  # Add answer options if present
                  if question.response_options.any?
                    question_params[:response_options] = question.response_options.map do |option|
                      {
                        body: option.body,
                        free_text: option.free_text
                      }
                    end
                  end

                  # Add matrix rows if present
                  if question.matrix_rows.any?
                    question_params[:matrix_rows] = question.matrix_rows.map do |row|
                      {
                        body: row.body,
                        position: row.position
                      }
                    end
                  end

                  # Add display conditions if present
                  if question.display_conditions.any?
                    question_params[:display_conditions] = question.display_conditions.map do |condition|
                      {
                        decidim_question_id: condition.decidim_question_id,
                        decidim_response_option_id: condition.decidim_response_option_id,
                        decidim_condition_question_id: condition.decidim_condition_question_id,
                        condition_type: condition.condition_type,
                        mandatory: condition.mandatory
                      }
                    end
                  end

                  # Add question_extended if present
                  if question.question_extended.present?
                    question_params[:question_extended] = {
                      min_characters: question.question_extended.min_characters
                    }
                  end

                  question_params
                end
              }
            }
          end
        end
      end
    end
  end
end
