# frozen_string_literal: true

module Decidim
  module RestApi
    module V1
      class EventSerializer
        include RoutesHelper
        include LocalizedText

        def initialize(organization, locale = Decidim::PRIMARY_LOCALE)
          @organization = organization
          @locale = locale
        end

        def serialize(event)
          {
            id: event.id,
            tytul: text(event.title),
            opis: text(event.description),
            odbiorcy: event.recipients.first.sub("vplat_", ""),
            url: event_url(event, @organization),
            glowna_kategoria: event.main_category,
            kategorie: event.categories,
            zdalnie: event.online,
            stacjonarnie: event.in_person,
            lokalizacja: serialize_location(event),
            partner: serialize_partner(event),
            data_rozpoczecia_wydarzenia: event.event_start_date&.utc&.iso8601,
            data_zakonczenia_wydarzenia: event.event_end_date&.utc&.iso8601,
            data_rozpoczecia_rejestracji: event.registration_start_date&.utc&.iso8601,
            data_zakonczenia_rejestracji: event.registration_end_date&.utc&.iso8601,
            data_utworzenia: event.created_at&.utc&.iso8601
          }
        end

        def serialize_category(category)
          {
            id: category.id,
            nazwa: category.title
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

        def serialize_partner(event)
          {
            id: event.user.id,
            imie_i_nazwisko: event.user.full_name,
            organizacja_partnera: event.user.additional_data&.partner_organization&.name,
          }
        end

        def serialize_location(event)
          return nil unless event.location_type.present?

          if event.location_type_exact_address?
            {
              typ_lokalizacji: event.location_type,
              nazwa_miejsca: event.place_name,
              ulica: event.street_name,
              numer_budynku: event.building_no,
              kod_pocztowy: event.postal_code,
              miejscowosc: event.city,
              dzielnica: event.district,
              szerokosc_geograficzna: event.latitude,
              dlugosc_geograficzna: event.longitude
            }
          elsif event.location_type_districts?
            {
              typ_lokalizacji: event.location_type,
              dzielnice: event.districts
            }
          elsif event.location_type_online?
            {
              typ_lokalizacji: event.location_type
            }
          end
        end
      end
    end
  end
end
