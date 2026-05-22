module Decidim
  module Volunteering
    module Offers
      class OfferApplicationNote < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_application_notes"

        belongs_to :application,
                   class_name: "Decidim::Volunteering::Offers::OfferApplication",
                   foreign_key: "decidim_volunteering_offer_application_id"

      end
    end
  end
end