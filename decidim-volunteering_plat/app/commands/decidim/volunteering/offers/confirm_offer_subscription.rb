# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class ConfirmOfferSubscription < Decidim::Command

        def initialize(confirmation_token)
          @confirmation_token = confirmation_token
        end

        def call
          return broadcast(:invalid, :confirmation_token_expired) unless confirmation_token_valid?

          transaction do
            confirm_subscription!
          end
          send_subscription_confirmed_email
          broadcast(:ok)
        end

        private

        def confirm_subscription!
          return subscription if subscription.confirmed_at

          subscription.confirmation_token = nil
          subscription.confirmed_at = Time.zone.now
          subscription.save!
        end

        def subscription
          @subscription ||= Decidim::Volunteering::Offers::OfferSubscription.find_by(confirmation_token: @confirmation_token)
        end

        def confirmation_token_valid?
          subscription.created_at >= 24.hours.ago
        end

        def send_subscription_confirmed_email
          Decidim::Volunteering::Offers::OffersNewSubscriptionConfirmedMailer.subscription_confirmed_email(@subscription).deliver_later
        end
      end
    end
  end
end
