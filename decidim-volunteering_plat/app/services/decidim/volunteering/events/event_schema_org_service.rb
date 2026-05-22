# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class EventSchemaOrgService
        include SanitizeHelper
        include TranslatableAttributes

        def initialize(event)
          @event = event
        end

        def build
          schema = {
            "@context": "https://schema.org",
            "@type": "Event",
            "name": translated_attribute(@event.title),
            "description": strip_tags(translated_attribute(@event.description)).squish,
            "startDate": @event.event_start_date.iso8601,
            "endDate": @event.event_end_date.iso8601,
            "eventAttendanceMode": event_attendance_mode,
            "location": location,
            "eventSchedule": schedule,
            "about": I18n.t(@event.main_category, scope: "decidim.volunteering.events.categories")
          }

          add_keywords(schema)
          add_performer(schema)
          add_typical_age_range(schema)

          schema.to_json
        end

        private

        def add_keywords(schema)
          categories = [@event.main_category].concat(@event.categories)
          categories = categories.map { |category| I18n.t(category, scope: "decidim.volunteering.events.categories") }
          schema.merge!({ keywords: categories })
        end

        def add_performer(schema)
          return if @event.leading_person.blank?

          schema.merge!({ "performer": { "@type": "Person", "name": @event.leading_person } })
        end

        def add_typical_age_range(schema)
          return unless @event.age&.positive?

          schema.merge!({ "typicalAgeRange": "#{@event.age}-" })
        end

        def location
          location = []
          location << { "@type": "VirtualLocation" } if @event.online?
          location << place if @event.in_person?
          location.size > 1 ? location : location.first
        end

        def event_attendance_mode
          return "https://schema.org/MixedEventAttendanceMode" if @event.in_person? && @event.online?

          return "https://schema.org/OnlineEventAttendanceMode" if @event.online?

          "https://schema.org/OfflineEventAttendanceMode"
        end

        def place
          {
            "@type": "Place",
            "name": @event.place_name,
            "address": {
              "@type": "PostalAddress",
              "streetAddress": @event.full_street_name,
              "addressLocality": @event.city,
              "postalCode": @event.postal_code,
              "addressCountry": "PL"
            }
          }
        end

        def schedule
          {
            "@type": "Schedule",
            "startDate": @event.registration_start_date.to_date.iso8601,
            "endDate": @event.registration_end_date.to_date.iso8601,
            "startTime": @event.registration_start_date.strftime("%H:%M"),
            "endTime": @event.registration_end_date.strftime("%H:%M"),
            "scheduleTimezone": Time.zone.tzinfo.name
          }
        end
      end
    end
  end
end
