# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module EventHelper

        def event_icon_name(event_type)
          "event-#{event_type.gsub("_", '-')}"
        end

        def event_public_url(event)
          request.base_url + decidim_volunteering_events.event_path(event)
        end

        def category_link(category, model)
          search_params = { filter: { category: [category] } }
          filter_by_params(search_params, model)
        end

        def event_format_link(format, model)
          search_params = { filter: { form: [format] } }
          filter_by_params(search_params, model)
        end

        def filter_by_params(params, model)
          if model.volunteer_event?
            decidim_volunteering_events.volunteer_events_path(params)
          else
            decidim_volunteering_events.organizer_events_path(params)
          end
        end

        def schema_json
          Decidim::Volunteering::Events::EventSchemaOrgService.new(@event).build
        end
      end
    end
  end
end
