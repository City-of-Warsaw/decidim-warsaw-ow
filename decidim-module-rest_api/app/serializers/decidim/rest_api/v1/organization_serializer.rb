# frozen_string_literal: true

module Decidim
  module RestApi
    module V1
      class OrganizationSerializer
        include RoutesHelper
        include LocalizedText

        attr_reader :organization

        def initialize(organization, locale = Decidim::PRIMARY_LOCALE)
          @organization = organization
          @locale = locale
        end

        def serialize(organizer)
          {
            id: organizer.id,
            nazwa: organizer.name,
            skrocona_nazwa: organizer.short_name,
            opis: text(organizer.description),
            forma_prawna: organizer.legal_form,
            oddzial: organizer.is_branch,
            nip: organizer.nip,
            krs: organizer.krs,
            regon: organizer.regon,
            url: organizer_url(organizer, organization),
            adres: serialize_address(organizer),
            kontakt: serialize_contact(organizer),
            zweryfikowano: organizer.verified_at&.utc&.iso8601,
            data_utworzenia: organizer.created_at&.utc&.iso8601
          }
        end

        def serialize_address(organization)
          {
            ulica: organization.street_name,
            numer_budynku: organization.building_no,
            numer_lokalu: organization.apartment_no,
            miejscowosc: organization.city,
            kod_pocztowy: organization.postal_code
          }
        end

        def serialize_contact(organization)
          {
            email_kontaktowy: organization.contact_email,
            telefon_kontaktowy: organization.contact_phone,
            strona_internetowa: organization.website
          }
        end
      end
    end
  end
end
