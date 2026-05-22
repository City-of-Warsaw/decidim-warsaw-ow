# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferSubscribers < Decidim::Query

        def initialize(offer)
          @offer = offer
        end

        def query
          Decidim::Volunteering::Offers::OfferSubscription
            .left_outer_joins(:subscriber)
            .where.not(confirmed_at: nil)
            .joins(:categories)
            .where("districts && ARRAY[?]::varchar[] OR decidim_volunteering_offer_categories.id IN (?)", @offer.districts, @offer.category_ids)
            .where(offer_type:)
            .distinct
        end

        private

        def offer_type
          return "groups" if @offer.group_offer?

          "individuals"
        end
      end
    end
  end
end
