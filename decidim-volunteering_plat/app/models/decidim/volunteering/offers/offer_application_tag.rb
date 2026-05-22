# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferApplicationTag < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_application_tags"

        belongs_to :offer_application,
                   class_name: "Decidim::Volunteering::Offers::OfferApplication",
                   foreign_key: "decidim_volunteering_offer_application_id"
        belongs_to :offer_tag,
                   class_name: "Decidim::Volunteering::Offers::OfferTag",
                   foreign_key: "decidim_volunteering_offer_tag_id"

        validates :offer_application, presence: true
        validates :offer_tag, presence: true
        validates :decidim_volunteering_offer_application_id, uniqueness: { scope: :decidim_volunteering_offer_tag_id }
      end
    end
  end
end
