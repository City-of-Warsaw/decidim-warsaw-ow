# frozen_string_literal: true

module Decidim
  module Volunteering
    module Forms
      module RegistrationFormCreator
        extend ActiveSupport::Concern

        include TranslationsHelper
        include Decidim::VolunteeringPlat::TranslatableResourceHelper
        include Decidim::Volunteering::Forms::QuestionnaireQuestionsUpdater

        included do
          def process_registration_questionnaire

            set_questionnaire_base_fields

            if internal_registration?

              questionnaire_is_new = questionnaire_for.questionnaire.blank?
              create_questionnaire! if questionnaire_is_new

              # Check if offer was published - questionnaire can only be edited before first publication
              # After publication, questionnaire becomes locked regardless of whether there are applications
              was_published = offer_was_published?

              # If questionnaire is editable and offer wasn't published yet, validate and update
              # OR if this is a newly created questionnaire (cloning case), always update it
              should_update_questionnaire = (@questionnaire.questions_editable? && !was_published) || questionnaire_is_new

              if should_update_questionnaire

                if @questionnaire_form.invalid?
                  # For new questionnaires (cloning), we can skip validation errors from the form
                  # because the questions will be created fresh with new IDs
                  unless questionnaire_is_new
                    Rails.logger.error "[QUESTIONNAIRE] Questionnaire form is invalid during update: #{@questionnaire_form.errors.full_messages.join(', ')}"
                    return
                  end
                end

                # Use position-based matching for revision offers to handle ID mismatches
                update_questionnaire_questions(@questionnaire_form, @questionnaire, use_position_matching: true)

                delete_answers unless @questionnaire.published?
                update_questionnaire
              else
                Rails.logger.warn "[QUESTIONNAIRE] Questionnaire not editable or already published - skipping update"
              end

              return
            end

            @questionnaire.destroy if @questionnaire
          end

          # Check if the offer/event has been published at least once
          # Questionnaire can only be edited before the first publication
          def offer_was_published?
            resource = questionnaire_for

            # For new resources that aren't persisted yet, they haven't been published
            return false unless resource.persisted?

            # Get the main resource (either the resource itself or its parent)
            main_resource = if resource.respond_to?(:parent_offer) && resource.parent_offer.present?
                              resource.parent_offer
                            else
                              resource
                            end

            # Handle Events (use event_status field)
            if main_resource.is_a?(Decidim::Volunteering::Event)
              # Check if this is a newly created event (cloned) that doesn't have a questionnaire yet
              # In this case, it's not published and should allow questionnaire editing
              return false unless main_resource.questionnaire.present?

              # Check if questionnaire exists and has any applications
              # If there are applications, the event was published and used, so questionnaire shouldn't be edited
              has_applications = main_resource.applications.exists?
              return true if has_applications

              # Events are considered published only if in archived status
              # Active events can still have their questionnaires edited if there are no applications yet
              return true if main_resource.event_status_archived?
              return false
            end

            # Handle Offers (use status field)
            # Check if main offer has published status or was published before
            # Published statuses include: active, published_changes_required, published_verifying, expired, archived
            main_resource.status_active? ||
              main_resource.status_published_changes_required? ||
              main_resource.status_published_verifying? ||
              main_resource.status_expired? ||
              main_resource.status_archived?
          end

          def create_questionnaire!
            transaction do
              @questionnaire = Decidim::Forms::Questionnaire.new(questionnaire_for:)
              @questionnaire.save!
            end
          end

          def questionnaire_for
            raise NotImplementedError
          end

          def update_questionnaire
            @questionnaire.update!(title: @questionnaire_form.title || empty_translatable,
                                   description: @questionnaire_form.description || empty_translatable,
                                   tos: @questionnaire_form.tos || empty_translatable)
          end

          def delete_answers
            @questionnaire.responses.destroy_all
          end

          def internal_registration?
            @form.registration_method.to_sym == :decidim_form
          end

          def set_questionnaire_base_fields
            @questionnaire_form.title = @questionnaire&.title || create_translatable_resource("Formularz rejestracji")
            @questionnaire_form.description = @questionnaire&.description || create_translatable_resource
            @questionnaire_form.tos = @questionnaire&.tos || create_translatable_resource("Zgody")
          end
        end
      end
    end
  end
end
