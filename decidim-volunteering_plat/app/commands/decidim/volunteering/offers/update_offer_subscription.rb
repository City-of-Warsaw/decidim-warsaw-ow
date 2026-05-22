# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class UpdateOfferSubscription < Decidim::Command

        attr_reader :subscription, :form

        def initialize(subscription, form)
          @subscription = subscription
          @form = form
        end

        def call
          return broadcast(:invalid) if form.invalid?
          return broadcast(:invalid) unless subscription.present?
          return broadcast(:invalid) unless can_update?

          transaction do
            update_subscription!
            update_subscription_categories
          end

          send_update_notification

          broadcast(:ok)
        end

        private

        def can_update?
          # Only allow updating own subscription (for logged-in users)
          return false unless form.current_user.present?
          return false unless subscription.subscriber.user == form.current_user
          
          true
        end

        def update_subscription!
          subscription.update!(
            districts: form.districts.compact_blank,
            offer_type: form.offer_type
          )
        end

        def update_subscription_categories
          # Remove old categories
          subscription.subscribed_categories.destroy_all
          
          # Add new categories
          form.categories.compact_blank.each do |category_id|
            Decidim::Volunteering::Offers::OfferSubscriptionCategory.create!(
              subscription: subscription,
              decidim_volunteering_offer_category_id: category_id
            )
          end
        end

        def send_update_notification
          # Send email confirmation that subscription preferences were updated
          Decidim::Volunteering::Offers::OffersNewSubscriptionConfirmedMailer
            .subscription_confirmed_email(subscription)
            .deliver_later
        end
      end
    end
  end
end
