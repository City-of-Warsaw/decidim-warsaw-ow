# frozen_string_literal: true

module Decidim
  module RestApi
    module V1
      class OfferSerializer
        include RoutesHelper
        include LocalizedText

        def initialize(organization, locale = Decidim::PRIMARY_LOCALE)
          @organization = organization
          @locale = locale
        end

        def serialize(offer)
          {
            id: offer.id,
            tytul: text(offer.title),
            opis: text(offer.description),
            typ_oferty: offer.offer_types&.first,
            odbiorcy: offer.recipients,
            kategorie: offer.categories.map { |cat| serialize_category(cat) },
            organizator: serialize_organizer(offer.institution),
            lokalizacja: serialize_location(offer),
            url: offer_url(offer, @organization),
            widoczny_od: offer.visibility_start_date&.utc&.iso8601,
            widoczny_do: offer.visibility_end_date&.utc&.iso8601,
            data_utworzenia: offer.created_at&.utc&.iso8601,
          }
        end

        def serialize_category(category)
          {
            id: category.id,
            nazwa: text(category.title)
          }
        end

        def serialize_organizer(institution)
          return nil unless institution

          {
            id: institution.id,
            nazwa: institution.display_name,
            url: organizer_url(institution, @organization)
          }
        end

        def serialize_location(offer)
          return nil unless offer.location_type.present?

          if offer.location_type_exact_address?
            {
              typ_lokalizacji: offer.location_type,
              nazwa_miejsca: offer.place_name,
              ulica: offer.address_street,
              numer_budynku: offer.address_number,
              kod_pocztowy: offer.address_postal_code,
              miejscowosc: offer.address_city,
              dzielnica: offer.address_district,
              szerokosc_geograficzna: offer.latitude,
              dlugosc_geograficzna: offer.longitude
            }
          elsif offer.location_type_away?
            {
              typ_lokalizacji: offer.location_type,
              nazwa_miejsca: offer.place_name,
              ulica: offer.address_street,
              numer_budynku: offer.address_number,
              kod_pocztowy: offer.address_postal_code,
              miejscowosc: offer.address_city,
              szerokosc_geograficzna: offer.latitude,
              dlugosc_geograficzna: offer.longitude
            }
          elsif offer.location_type_districts?
            {
              typ_lokalizacji: offer.location_type,
              dzielnice: offer.districts
            }
          elsif offer.location_type_online?
            {
              typ_lokalizacji: offer.location_type
            }
          end
        end
      end
    end
  end
end
