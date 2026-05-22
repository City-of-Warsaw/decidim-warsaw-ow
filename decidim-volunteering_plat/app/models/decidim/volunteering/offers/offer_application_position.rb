module Decidim
  module Volunteering
    module Offers
      class OfferApplicationPosition < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_application_positions"

        belongs_to :application,
                   class_name: "Decidim::Volunteering::Offers::OfferApplication",
                   foreign_key: "decidim_volunteering_offer_application_id"
        belongs_to :position,
                   class_name: "Decidim::Volunteering::Position",
                   foreign_key: "decidim_volunteering_offer_position_id"
      end
    end
  end
end
