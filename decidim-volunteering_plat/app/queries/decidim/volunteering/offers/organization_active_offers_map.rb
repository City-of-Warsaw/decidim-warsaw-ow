# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OrganizationActiveOffersMap < Decidim::Query

        attr_reader :organization

        def initialize(query)
          @query = query
        end

        def query
          @query.location_type_exact_address
                .geocoded.select(:id, :title, :latitude, :longitude, :address_street, :address_number, :address_premises, :address_postal_code, :address_city, :address_district)
        end
      end
    end
  end
end
