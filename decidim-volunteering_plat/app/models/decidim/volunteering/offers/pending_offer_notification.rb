# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class PendingOfferNotification < ApplicationRecord
        self.table_name = "decidim_volunteering_pending_offer_notifications"

        belongs_to :offer,
                   class_name: "Decidim::Volunteering::Offer",
                   foreign_key: "decidim_volunteering_offer_id"

        belongs_to :subscription,
                   class_name: "Decidim::Volunteering::Offers::OfferSubscription",
                   foreign_key: "decidim_volunteering_offer_subscription_id"

        validates :offer, presence: true
        validates :subscription, presence: true
        validates :decidim_volunteering_offer_subscription_id,
                  uniqueness: { scope: :decidim_volunteering_offer_id }

        scope :pending, -> { where(created_at: 24.hours.ago..Time.current) }
        scope :stale, -> { where("created_at < ?", 48.hours.ago) }
      end
    end
  end
end
