# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        class CancelEvent < Decidim::Command

          def initialize(event, current_user)
            @event = event
            @current_user = current_user
          end

          def call
            Decidim.traceability.perform_action!(:cancel, @event, @current_user) do
              transaction do
                @event.event_status = Event::EVENT_STATUS_CANCELLED
                @event.save!
              end

              # Send email notifications via dedicated mailer
              notify_registered_users

              # Send in-app notification only (without email from the event)
              send_notification

              broadcast(:ok, @event)
            end
          end

          private

          # Send email notifications to all users registered for the event
          # Different emails are sent based on user role (volunteer vs organizer)
          def notify_registered_users
            registered_users = get_registered_users

            registered_users.find_each do |user|
              if user.volunteer?
                Decidim::Volunteering::Events::Admin::Events::EventCancelMailer
                  .notify_volunteer_by_email(user, @event)
                  .deliver_later
              elsif user.organizer?
                Decidim::Volunteering::Events::Admin::Events::EventCancelMailer
                  .notify_organizer_by_email(user, @event)
                  .deliver_later
              end
            end
          end

          # Get all users registered for the event (both volunteers and organizers)
          # Avoids N+1 queries by using joins
          def get_registered_users
            Decidim::User
              .joins(:event_applications)
              .where(
                decidim_volunteering_event_applications: {
                  decidim_volunteering_event_id: @event.id
                },
                deleted_at: nil
              )
              .distinct
          end

          # Send in-app notification only (no email from this notification)
          # Email is sent separately via EventCancelMailer with role-specific content
          def send_notification
            affected_users = get_registered_users.to_a

            return if affected_users.empty?

            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.events.event_canceled",
              event_class: Decidim::Volunteering::Events::Admin::Events::CancelEventEvent,
              resource: @event,
              affected_users: affected_users,
              force_send: true  # Force send notification but email_subject returns false so no email
            )
          end
        end
      end
    end
  end
end
