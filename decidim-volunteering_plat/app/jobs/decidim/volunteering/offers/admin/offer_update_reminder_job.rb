# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferUpdateReminderJob < ApplicationJob
          queue_as :default

          def perform(*args)
            # Find active offers where last_activated_at was between 90 and 91 days ago
            # Run once daily to catch all offers from that day
            ninety_days_ago_start = 90.days.ago.beginning_of_day
            ninety_days_ago_end = 90.days.ago.end_of_day

            offers = Decidim::Volunteering::Offer
                       .status_active
                       .where("last_activated_at >= ? AND last_activated_at <= ?",
                              ninety_days_ago_start,
                              ninety_days_ago_end)
                       .where.not(last_activated_at: nil)

            sent_count = 0
            # Fix: Use find_each for memory-efficient batch processing
            offers.find_each do |offer|
              begin
                Decidim::Volunteering::Offers::Admin::VerificationOfferMailer
                  .send_offer_update_reminder(offer)
                  .deliver_later
                sent_count += 1
              rescue StandardError => e
                Rails.logger.error "[OfferUpdateReminderJob] Failed to send reminder for offer #{offer.id}: #{e.message}"
              end
            end

            Rails.logger.info "[OfferUpdateReminderJob] Sent #{sent_count} reminder(s) for offers activated 90 days ago." if sent_count > 0
          end
        end
      end
    end
  end
end
