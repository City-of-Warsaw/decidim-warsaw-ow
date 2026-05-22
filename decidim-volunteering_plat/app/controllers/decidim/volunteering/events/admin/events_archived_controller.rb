# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        class EventsArchivedController < Decidim::Volunteering::Events::Admin::ApplicationController

          layout "decidim/admin/events"

          include EventsBreadcrumbs
          include Filterable

          helper EventHelper

          helper_method :event, :blank_event_sponsorship, :registration_method_options, :published_at_options, :applied_filter?

          def index
            enforce_permission_to :enter, :volunteering_events
            @events = filtered_collection
          end

          private

          def events
            @events ||= Decidim::Volunteering::Events::OrganizationArchivedEvents.new(current_user).query
          end
        end
      end
    end
  end
end
