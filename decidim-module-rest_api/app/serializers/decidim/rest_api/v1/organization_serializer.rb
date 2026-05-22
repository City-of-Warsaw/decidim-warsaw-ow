# frozen_string_literal: true

module Decidim
  module RestApi
    module V1
      class OrganizationSerializer
        include RoutesHelper

        attr_reader :organization

        def initialize(organization)
          @organization = organization
        end

        def serialize(organizer)
          {
            id: organizer.id,
            name: organizer.name,
            short_name: organizer.short_name,
            description: organizer.description,
            legal_form: organizer.legal_form,
            is_branch: organizer.is_branch,
            nip: organizer.nip,
            krs: organizer.krs,
            regon: organizer.regon,
            url: organizer_url(organizer, organization),
            address: serialize_address(organizer),
            contact: serialize_contact(organizer),
            verified_at: organizer.verified_at,
            created_at: organizer.created_at
          }
        end

        def serialize_address(organization)
          {
            street: organization.street_name,
            building_no: organization.building_no,
            apartment_no: organization.apartment_no,
            city: organization.city,
            postal_code: organization.postal_code
          }
        end

        def serialize_contact(organization)
          {
            email: organization.contact_email,
            phone: organization.contact_phone,
            website: organization.website
          }
        end
      end
    end
  end
end
