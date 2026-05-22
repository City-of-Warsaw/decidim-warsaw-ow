# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferTags < Decidim::Query

          def self.for(offer)
            new(offer).query
          end

          def initialize(offer)
            @offer = offer
          end

          def query
            Decidim::Volunteering::Offers::OfferTag.where(decidim_volunteering_offer_id: @offer.id)
          end
        end
      end
    end
  end
end
