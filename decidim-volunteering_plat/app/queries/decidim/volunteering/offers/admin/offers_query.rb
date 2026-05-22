# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OffersQuery < Decidim::Query

          def initialize(organization, filters = {})
            @organization = organization
            @filters = filters || {}
          end

          def query
            query = Decidim::Volunteering::Offer.where(organization: @organization)
            filter_by_status(query)
          end

          def filter_by_status(query)
            if @filters[:status_eq].present?
              query = query.where(status_eq: @filters[:status_eq])
            end

            query
          end
        end
      end
    end
  end
end
