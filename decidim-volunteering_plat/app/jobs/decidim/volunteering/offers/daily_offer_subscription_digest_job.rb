# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class DailyOfferSubscriptionDigestJob < ApplicationJob
        queue_as :offers_subscription

        def perform
          Rails.logger.info "[DailyOfferSubscriptionDigestJob] Starting daily digest delivery at #{Time.current}"

          # Get all pending notifications from last 24 hours, grouped by subscription
          pending_notifications = Decidim::Volunteering::Offers::PendingOfferNotification
                                    .pending
                                    .includes(:offer, subscription: :subscriber)
                                    .group_by(&:subscription)

          Rails.logger.info "[DailyOfferSubscriptionDigestJob] Found #{pending_notifications.size} subscriptions with pending notifications"

          pending_notifications.each do |subscription, notifications|
            next unless subscription.present?

            # Check if user wants to receive notifications
            subscriber = subscription.subscriber
            user = subscriber.user

            should_send = if user.present?
                            Decidim::Volunteering::NotificationHelper.user_wants_notification?(
                              user,
                              :email_oferta_subscrypcja_w,
                              default_value: true
                            )
                          else
                            # External subscriber without user account - always send
                            true
                          end

            next unless should_send

            # Get unique offers (in case of duplicates)
            offers = notifications.map(&:offer).uniq.compact

            next if offers.empty?

            begin
              # Send digest email with all new offers
              Decidim::Volunteering::Offers::NewOfferMailer
                .send_daily_digest_to_subscriber(subscription, offers)
                .deliver_now

              Rails.logger.info "[DailyOfferSubscriptionDigestJob] Sent digest to subscription ##{subscription.id} with #{offers.size} offers"

              # Delete processed notifications
              notifications.each(&:destroy)
            rescue StandardError => e
              Rails.logger.error "[DailyOfferSubscriptionDigestJob] Failed to send digest to subscription ##{subscription.id}: #{e.message}"
              Rails.logger.error e.backtrace.join("\n")
            end
          end

          # Cleanup stale notifications (older than 48 hours)
          deleted_count = Decidim::Volunteering::Offers::PendingOfferNotification.stale.delete_all
          Rails.logger.info "[DailyOfferSubscriptionDigestJob] Cleaned up #{deleted_count} stale notifications"

          Rails.logger.info "[DailyOfferSubscriptionDigestJob] Completed at #{Time.current}"
        end
      end
    end
  end
end
