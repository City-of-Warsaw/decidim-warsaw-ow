# frozen_string_literal: true

module Decidim
  module RestApi
    module V1
      class EventSerializer
        include RoutesHelper

        def initialize(organization)
          @organization = organization
        end

        def serialize(event)
          {
            id: event.id,
            title: event.title,
            description: event.description,
            recipients: event.recipients.first.sub("vplat_", ""),
            url: event_url(event, @organization),
            main_category: event.main_category,
            categories: event.categories,
            online: event.online,
            in_person: event.in_person,
            location: serialize_location(event),
            partner: serialize_partner(event),
            event_start_date: event.event_start_date&.iso8601,
            event_end_date: event.event_end_date&.iso8601,
            registration_start_date: event.registration_start_date&.iso8601,
            registration_end_date: event.registration_end_date&.iso8601,
            created_at: event.created_at&.iso8601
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

        def serialize_partner(event)
          {
            id: event.user.id,
            name: event.user.full_name,
            organization: event.user.additional_data&.partner_organization&.name,
          }
        end

        def serialize_location(event)
          return nil unless event.location_type.present?

          if event.location_type_exact_address?
            {
              type: event.location_type,
              place_name: event.place_name,
              street: event.street_name,
              building_no: event.building_no,
              postal_code: event.postal_code,
              city: event.city,
              district: event.district,
              lat: event.latitude,
              lng: event.longitude
            }
          elsif event.location_type_districts?
            {
              type: event.location_type,
              districts: event.districts
            }
          elsif event.location_type_online?
            {
              type: event.location_type
            }
          end
        end
      end
    end
  end
end
