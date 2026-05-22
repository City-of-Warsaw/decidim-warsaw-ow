# frozen_string_literal: true

module Decidim
  module Volunteering
    class GeocodingService

      def self.geocode(address)
        street = address[:street]
        city = address[:city]
        postal_code = address[:postal_code]

        geocoder_address = [street, city, postal_code].join(", ")

        data = Geocoder.search(geocoder_address, params: { countrycodes: "pl" }, language: "pl")

        data.first
      end
    end
  end
end
