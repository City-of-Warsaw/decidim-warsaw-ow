# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class DeleteEventApplication < Decidim::Command
        def initialize(event_application, current_user)
          @event_application = event_application
          @event = event_application.event
          @current_user = current_user
        end

        def call
          destroy_event_application!
          notify_partner
          broadcast(:ok)
        end

        private

        attr_reader :event, :event_application, :current_user

        def destroy_event_application!
          Decidim.traceability.perform_action!(
            :delete,
            event_application,
            current_user,
            extra_log_attributes
          ) do
            event_application.destroy!
            remove_questionnaire_answers!
          end
        end

        def remove_questionnaire_answers!
          return unless event_application.event.questionnaire

          Decidim::Forms::Response.where(
            user: event_application.user,
            questionnaire: event_application.event.questionnaire
          ).destroy_all
        end

        # Send notification to partner about participant withdrawal
        # Uses the stable Event resource to avoid cascade deletion
        def notify_partner
          partner = event_application.event.user
          return unless partner

          # Create only system notification without email
          Decidim::Notification.create!(
            user: partner,
            resource: event_application.event,
            event_name: "decidim.events.volunteering.events.participant_resignation",
            event_class: "Decidim::Volunteering::Events::Admin::Events::ParticipantResignationEvent",
            extra: {
              event_id: event_application.event.id,
              event_title: event_application.event.title,
              event_application_id: event_application.id,
              withdrawn_by_user: event_application.user.id
            }
          )
        end

        def extra_log_attributes
          {
            event: {
              id: event.id,
              title: event.title
            },
            volunteer: {
              id: event_application.user&.id,
              first_name: event_application.user&.additional_data&.first_name,
              last_name: event_application.user&.additional_data&.last_name,
            }
          }
        end
      end
    end
  end
end
