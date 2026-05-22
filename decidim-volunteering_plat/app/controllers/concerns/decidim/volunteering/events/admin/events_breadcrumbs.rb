# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        module EventsBreadcrumbs
          extend ActiveSupport::Concern
          included do
            helper_method :context_breadcrumb_items

            add_breadcrumb_item_from_menu :admin_events_menu
          end

          private

          def current_event_path
            decidim_admin_volunteering_events.edit_event_path(event)
          end

          def context_breadcrumb_items
            @context_breadcrumb_items ||= [current_event_breadcrumb_item].flatten.compact_blank
          end

          def current_event_breadcrumb_item
            return {} if event_id.blank?

            {
              label: translated_attribute(event.title),
              url: current_event_path,
              active: true,
              resource: event
            }
          end

          def event
            @event ||= Event.find(event_id)
          end

          def event_id
            params[:event_id] || params[:id]
          end
        end
      end
    end
  end
end
