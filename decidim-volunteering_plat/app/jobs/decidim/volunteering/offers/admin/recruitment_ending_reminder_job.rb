# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Job that sends reminder emails to organizers when recruitment for their offer
        # is ending in 72 hours (3 days). Runs daily at midnight to check offers.
        class RecruitmentEndingReminderJob < ApplicationJob
          queue_as :default

          def perform(*args)
            # Find active offers where visibility_end_date is exactly 3 days from now
            # Since visibility dates are set at midnight, we check for offers ending
            # on the target date (current date + 3 days)
            target_date = 3.days.from_now.to_date
            
            offers = Decidim::Volunteering::Offer
                       .status_active
                       .where("DATE(visibility_end_date) = ?", target_date)

            offers.each do |offer|
              begin
                Decidim::Volunteering::Offers::Admin::VerificationOfferMailer
                  .send_recruitment_ending_soon_to_organizer(offer)
                  .deliver_later
              rescue StandardError => e
                Rails.logger.error "[RecruitmentEndingReminderJob] Failed to send reminder for offer #{offer.id}: #{e.message}"
              end
            end

            Rails.logger.info "[RecruitmentEndingReminderJob] Sent #{offers.size} reminder(s) for offers ending in 3 days." if offers.any?
          end
        end
      end
    end
  end
end
