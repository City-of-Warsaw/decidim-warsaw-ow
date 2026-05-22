# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Job to send upcoming event/block reminders to volunteers 48h before start
        # Runs hourly to check for events/blocks starting in 48-49 hours
        # EMAIL_OFERTA_WYDARZENIE_NADCHODZĄCE_W
        class UpcomingEventReminderJob < ApplicationJob
          queue_as :default

          def perform(*args)
            # Time window: events/blocks starting between 48 and 49 hours from now
            reminder_start_time = 48.hours.from_now
            reminder_end_time = 49.hours.from_now

            Rails.logger.info "[UpcomingEventReminderJob] Checking for events/blocks between #{reminder_start_time} and #{reminder_end_time}"

            # Find all blocks (both virtual and user-defined) starting in 48-49 hours
            # that belong to active offers and have active registrations
            blocks_to_notify = Decidim::Volunteering::Offers::OfferEventBlock
                                 .joins(offer_event: :offer)
                                 .where(
                                   'decidim_volunteering_offer_event_blocks.start_at >= ? AND decidim_volunteering_offer_event_blocks.start_at < ?',
                                   reminder_start_time,
                                   reminder_end_time
                                 )
                                 .where(decidim_volunteering_offers: { status: 'active' })
                                 .includes(
                                   offer_event: :offer,
                                   active_registrations: { offer_application: :user }
                                 )

            total_reminders_sent = 0

            blocks_to_notify.find_each do |block|
              begin
                reminders_for_block = send_reminders_for_block(block)
                total_reminders_sent += reminders_for_block
              rescue StandardError => e
                Rails.logger.error "[UpcomingEventReminderJob] Failed to send reminders for block #{block.id}: #{e.message}"
                Rails.logger.error e.backtrace.join("\n")
              end
            end

            Rails.logger.info "[UpcomingEventReminderJob] Sent #{total_reminders_sent} reminder(s)" if total_reminders_sent > 0
          end

          private

          # Send reminders to all registered volunteers for a specific block
          # Uses notification settings to filter volunteers who want to receive reminders
          def send_reminders_for_block(block)
            offer = block.offer_event.offer
            organization = offer.organization
            sent_count = 0

            # Get all active registrations for this block
            # Only for accepted or in_recruitment applications
            registrations = block.active_registrations
                                 .joins(:offer_application)
                                 .where(
                                   decidim_volunteering_offer_applications: {
                                     application_status: ['accepted', 'in_recruitment']
                                   }
                                 )
                                 .includes(offer_application: :user)

            # Get unique users from registrations
            users = registrations.map { |reg| reg.offer_application.user }.compact.uniq

            return 0 if users.empty?

            # Filter users who want to receive upcoming event notifications
            # Uses NotificationHelper to avoid N+1 queries
            users_to_notify = filter_users_with_notifications(users, organization)

            users_to_notify.each do |user|
              begin
                Decidim::Volunteering::Offers::Admin::UpcomingEventReminderMailer
                  .send_upcoming_event_reminder(user, block, offer)
                  .deliver_later

                sent_count += 1
              rescue StandardError => e
                Rails.logger.error "[UpcomingEventReminderJob] Failed to send email to user #{user.id}: #{e.message}"
              end
            end

            Rails.logger.info "[UpcomingEventReminderJob] Sent #{sent_count} reminder(s) for block #{block.id} (#{block.virtual_block? ? 'virtual' : 'user-defined'})"
            sent_count
          end

          # Filter users by notification preference using database query
          # Avoids N+1 by filtering at database level
          def filter_users_with_notifications(users, organization)
            return [] if users.empty?

            user_ids = users.map(&:id)

            # Use NotificationHelper pattern but optimized for batch processing
            Decidim::User
              .where(id: user_ids, organization: organization, deleted_at: nil)
              .where(
                "notification_settings->>'email_oferta_wydarzenie_nadchodzace_w' IS NULL OR notification_settings->>'email_oferta_wydarzenie_nadchodzace_w' = 'true'"
              )
              .to_a
          end
        end
      end
    end
  end
end
