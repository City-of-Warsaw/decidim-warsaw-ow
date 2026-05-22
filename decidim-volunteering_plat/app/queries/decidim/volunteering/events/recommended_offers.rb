# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class RecommendedOffers < Decidim::Query

        def initialize(organization, limit = 4)
          @organization = organization
          @limit = limit
        end

        def query
          Decidim::Volunteering::Offers::OrganizationActiveOffers
            .new(@organization)
            .query
            .limit(@limit)
        end
      end
    end
  end
end
