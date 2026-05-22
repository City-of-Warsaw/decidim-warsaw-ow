# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferDetailsCell < Decidim::ViewModel

        def online
          false
        end

        def address
          {
            full_street_name: model.full_street_name,
            zip_code: model.address_postal_code,
            city: model.address_city,
            district: translated_district,
            latitude: model.latitude,
            longitude: model.longitude,
            place_name: model.place_name
          }
        end

        def formatted_street
          street = "#{model.address_street} #{model.address_number}"
          if model.address_premises.present?
            street += "/#{model.address_premises}"
          end
          street
        end

        def translated_district
          I18n.t("districts.warsaw.#{model.address_district}", scope: "decidim.volunteering.offers") if model.address_district.present?
        end
      end
    end
  end
end
