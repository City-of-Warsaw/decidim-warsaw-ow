module Decidim
  module Volunteering
    module Offers
      class OfferSubscriber < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_subscribers"

        has_one :offer_subscription,
                class_name: "Decidim::Volunteering::Offers::OfferSubscription",
                foreign_key: "decidim_volunteering_offer_subscriber_id"

        belongs_to :user,
                   class_name: "Decidim::User",
                   foreign_key: "decidim_user_id",
                   optional: true
      end
    end
  end
end
