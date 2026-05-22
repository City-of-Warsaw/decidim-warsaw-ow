module Decidim
  module Volunteering
    module Offers
      class OfferSubscriptionCategory < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_subscription_categories"

        belongs_to :subscription,
                   class_name: "Decidim::Volunteering::Offers::OfferSubscription",
                   foreign_key: "decidim_volunteering_offer_subscription_id"

        belongs_to :category,
                   class_name: "Decidim::Volunteering::Offers::Category",
                   foreign_key: "decidim_volunteering_offer_category_id"
      end
    end
  end
end
