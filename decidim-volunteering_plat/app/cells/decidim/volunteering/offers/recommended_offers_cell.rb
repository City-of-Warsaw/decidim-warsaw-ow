# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class RecommendedOffersCell < Decidim::ViewModel

        helper OffersPathHelper

        def recommended_offers
          Decidim::Volunteering::Offers::RecommendedOffers.new(current_organization, model).query
        end
      end
    end
  end
end
