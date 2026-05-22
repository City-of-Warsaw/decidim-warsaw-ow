# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Job that sends reminder emails to volunteers to rate the organizer
        # 30 days after they were accepted. Runs daily at midnight to check applications.
        class RateOrganizerReminderJob < ApplicationJob
          queue_as :default

          def perform(*args)
            # Find applications where accepted_at was between 30 and 31 days ago
            # Run once daily to catch all applications from that day
            thirty_days_ago_start = 30.days.ago.beginning_of_day
            thirty_days_ago_end = 30.days.ago.end_of_day

            applications = Decidim::Volunteering::Offers::OfferApplication
                             .where(application_status: "accepted")
                             .where("accepted_at >= ? AND accepted_at <= ?",
                                    thirty_days_ago_start,
                                    thirty_days_ago_end)
                             .where.not(accepted_at: nil)
                             .where.not(decidim_user_id: nil)

            sent_count = 0
            # Fix: Use find_each for memory-efficient batch processing
            applications.find_each do |application|
              begin
                # Mail cannot be disabled by user - it's mandatory
                Decidim::Volunteering::Offers::Admin::VerificationOfferMailer
                  .send_rate_organizer_reminder_to_volunteer(application)
                  .deliver_later
                sent_count += 1
              rescue StandardError => e
                Rails.logger.error "[RateOrganizerReminderJob] Failed to send reminder for application #{application.id}: #{e.message}"
              end
            end

            Rails.logger.info "[RateOrganizerReminderJob] Sent #{sent_count} reminder(s) to volunteers accepted 30 days ago." if sent_count > 0
          end
        end
      end
    end
  end
end
