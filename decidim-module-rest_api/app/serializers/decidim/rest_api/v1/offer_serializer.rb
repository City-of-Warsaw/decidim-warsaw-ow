# frozen_string_literal: true

module Decidim
  module RestApi
    module V1
      class OfferSerializer
        include RoutesHelper

        def initialize(organization)
          @organization = organization
        end

        def serialize(offer)
          {
            id: offer.id,
            title: offer.title,
            description: offer.description,
            offer_type: offer.offer_types&.first,
            recipients: offer.recipients,
            categories: offer.categories.map { |cat| serialize_category(cat) },
            organizer: serialize_organizer(offer.institution),
            location: serialize_location(offer),
            url: offer_url(offer, @organization),
            visibility_start_date: offer.visibility_start_date&.iso8601,
            visibility_end_date: offer.visibility_end_date&.iso8601,
            created_at: offer.created_at&.iso8601,
          }
        end

        def serialize_category(category)
          {
            id: category.id,
            name: category.title
          }
        end

        def serialize_organizer(institution)
          return nil unless institution

          {
            id: institution.id,
            name: institution.display_name,
            url: organizer_url(institution, @organization)
          }
        end

        def serialize_location(offer)
          return nil unless offer.location_type.present?

          if offer.location_type_exact_address?
            {
              type: offer.location_type,
              place_name: offer.place_name,
              street: offer.address_street,
              building_no: offer.address_number,
              postal_code: offer.address_postal_code,
              city: offer.address_city,
              district: offer.address_district,
              lat: offer.latitude,
              lng: offer.longitude
            }
          elsif offer.location_type_away?
            {
              type: offer.location_type,
              place_name: offer.place_name,
              street: offer.address_street,
              building_no: offer.address_number,
              postal_code: offer.address_postal_code,
              city: offer.address_city,
              lat: offer.latitude,
              lng: offer.longitude
            }
          elsif offer.location_type_districts?
            {
              type: offer.location_type,
              districts: offer.districts
            }
          elsif offer.location_type_online?
            {
              type: offer.location_type
            }
          end
        end
      end
    end
  end
end
