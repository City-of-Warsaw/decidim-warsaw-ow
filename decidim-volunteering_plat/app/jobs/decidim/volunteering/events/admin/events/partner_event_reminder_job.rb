# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        module Events
          # Job to send upcoming partner event reminders to registered users 48h before event starts
          # Runs once daily at 8:00 AM to check for events on the day that is 48 hours ahead
          # Since partner events have dates without specific times, we check the entire day
          class PartnerEventReminderJob < ApplicationJob
            queue_as :default

            def perform(*args)
              # Check all events on the day that is 48 hours from now
              # Partner events are stored with dates only (no specific times)
              # So we check the entire day from 00:00:00 to 23:59:59
              target_day = 2.days.from_now.beginning_of_day
              reminder_start_time = target_day.beginning_of_day
              reminder_end_time = target_day.end_of_day

              Rails.logger.info "[PartnerEventReminderJob] Checking for partner events on #{target_day.to_date} (#{reminder_start_time} to #{reminder_end_time})"

              # Find all active partner events on the target day (48 hours ahead)
              events_to_notify = Decidim::Volunteering::Event
                                   .event_status_active
                                   .where(
                                     'event_start_date >= ? AND event_start_date <= ?',
                                     reminder_start_time,
                                     reminder_end_time
                                   )
                                   .includes(:organization, applications: :user)

              total_reminders_sent = 0

              events_to_notify.find_each do |event|
                begin
                  reminders_for_event = send_reminders_for_event(event)
                  total_reminders_sent += reminders_for_event
                rescue StandardError => e
                  Rails.logger.error "[PartnerEventReminderJob] Failed to send reminders for event #{event.id}: #{e.message}"
                  Rails.logger.error e.backtrace.join("\n")
                end
              end

              Rails.logger.info "[PartnerEventReminderJob] Sent #{total_reminders_sent} reminder(s)" if total_reminders_sent > 0
            end

            private

            # Send reminders to all registered users for a specific partner event
            # Uses notification settings to filter users who want to receive reminders
            def send_reminders_for_event(event)
              organization = event.organization
              sent_count = 0

              # Get all users with applications to this event
              users = event.applications.map(&:user).compact.uniq

              return 0 if users.empty?

              # Filter users who want to receive upcoming event notifications
              # notification setting key: email_oferta_wydarzenie_nadchodzace_w (for volunteers)
              # or email_wydarzenie_nadchodzace_w_o_org (for organizers)
              users_to_notify = filter_users_with_notifications(users, organization)

              users_to_notify.each do |user|
                begin
                  Decidim::Volunteering::Events::Admin::Events::PartnerEventReminderMailer
                    .send_partner_event_reminder(user, event)
                    .deliver_later

                  sent_count += 1
                rescue StandardError => e
                  Rails.logger.error "[PartnerEventReminderJob] Failed to send email to user #{user.id}: #{e.message}"
                end
              end

              Rails.logger.info "[PartnerEventReminderJob] Sent #{sent_count} reminder(s) for event #{event.id}: #{event.title}"
              sent_count
            end

            # Filter users by notification preference using database query
            # Avoids N+1 by filtering at database level
            # Uses different notification keys based on user role (volunteer vs organizer)
            def filter_users_with_notifications(users, organization)
              return [] if users.empty?

              user_ids = users.map(&:id)

              # Build query that checks both volunteer and organizer notification settings
              # Volunteers use: email_oferta_wydarzenie_nadchodzace_w
              # Organizers use: email_wydarzenie_nadchodzace_w_o_org
              Decidim::User
                .where(id: user_ids, organization: organization, deleted_at: nil)
                .where(
                  <<~SQL
                    (
                      (roles @> ARRAY['vplat_volunteer']::varchar[] AND 
                       (notification_settings->>'email_oferta_wydarzenie_nadchodzace_w' IS NULL OR 
                        notification_settings->>'email_oferta_wydarzenie_nadchodzace_w' = 'true'))
                      OR
                      (roles @> ARRAY['vplat_organizer']::varchar[] AND 
                       (notification_settings->>'email_wydarzenie_nadchodzace_w_o_org' IS NULL OR 
                        notification_settings->>'email_wydarzenie_nadchodzace_w_o_org' = 'true'))
                    )
                  SQL
              )
                .to_a
            end
          end
        end
      end
    end
  end
end
