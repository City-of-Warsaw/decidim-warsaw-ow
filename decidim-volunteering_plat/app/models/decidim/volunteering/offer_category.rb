# frozen_string_literal: true

module Decidim
  module Volunteering
    class OfferCategory < ApplicationRecord
      self.table_name = "decidim_volunteering_offers_categories"

      belongs_to :offer,
                 class_name: "Decidim::Volunteering::Offer",
                 foreign_key: "decidim_volunteering_offer_id"

      belongs_to :offer_category,
                 class_name: "Decidim::Volunteering::Offers::Category",
                 foreign_key: "decidim_volunteering_offer_category_id"
    end
  end
end
