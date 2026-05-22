# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class EventsController < ApplicationController

        include Decidim::VolunteeringPlat::PaginableEvents
        include FilterResource
        include TranslatableAttributes

        include EventsFilteringHelper

        helper EventHelper
        helper EventsFilteringHelper
        helper Decidim::Volunteering::Offers::OffersPathHelper
        helper Decidim::MapHelper
        helper Decidim::VolunteeringPlat::DataFormattingHelper
        helper Decidim::VolunteeringPlat::PaginationHelper
        helper Decidim::Volunteering::Events::ApplicationHelper

        helper_method :events, :offers

        def index
          @title = t("title.default", scope: "decidim.volunteering.events.page")
          @events_path = events_path
        end

        def show
          @event = Decidim::Volunteering::Event.find(params[:id])
          enforce_permission_to(:read, :event, event: @event)
          UpdateEventVisitsCount.call(params[:id])
          @recommended_events ||= Decidim::Volunteering::Events::RecommendedEvents.new(current_organization, @event).query
        end

        def organizer
          @context = :organizer
          @query = Decidim::Volunteering::Events::OrganizerEvents.new(current_organization, filter_params)
          counters(@query)
          @events ||= paginate(@query.query)
          @title = t("title.organizer", scope: "decidim.volunteering.events.page")
          @events_path = organizer_events_path

          render :index
        end

        def volunteer
          @context = :volunteer
          @query = Decidim::Volunteering::Events::VolunteerEvents.new(current_organization, filter_params)
          counters(@query)
          @events ||= paginate(@query.query)
          @title = t("title.volunteer", scope: "decidim.volunteering.events.page")
          @events_path = volunteer_events_path

          render :index
        end

        private

        def events
          @events ||= Decidim::Volunteering::Events::PublicEvents.new(current_organization, filter_params).query
        end

        def default_filter_params
          {
            category: [],
            form: [],
            start_date: nil,
            end_date: nil,
            age: nil
          }
        end

        def counters(query)
          @counters = Decidim::Volunteering::Events::EventsFilteringCounters.new(query).query
          @category_counters = get_category_counters(@counters[:category])
          @age_counters = get_age_counters(@counters[:age])
          @format_type_counters = get_format_type_counters(@counters[:format_type])
        end

        def offers
          @offers ||= Decidim::Volunteering::Events::RecommendedOffers.new(current_organization).query
        end
      end
    end
  end
end
