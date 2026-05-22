module Decidim::Volunteering::Offers
  class OfferSubscription < ApplicationRecord
    self.table_name = "decidim_volunteering_offer_subscriptions"

    before_create -> { create_unsubscribe_token }

    belongs_to :subscriber,
               class_name: "Decidim::Volunteering::Offers::OfferSubscriber",
               foreign_key: "decidim_volunteering_offer_subscriber_id",
               dependent: :destroy

    belongs_to :organization,
               class_name: "Decidim::Organization",
               foreign_key: "decidim_organization_id"

    has_many :subscribed_categories,
             class_name: "Decidim::Volunteering::Offers::OfferSubscriptionCategory",
             foreign_key: "decidim_volunteering_offer_subscription_id",
             dependent: :destroy

    has_many :categories,
             through: :subscribed_categories,
             source: :category

    private

    def create_unsubscribe_token
      self.unsubscribe_token = SecureRandom.hex(32)
    end
  end
end
