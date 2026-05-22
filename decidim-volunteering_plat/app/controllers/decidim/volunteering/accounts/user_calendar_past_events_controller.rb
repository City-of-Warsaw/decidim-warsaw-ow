# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      class UserCalendarPastEventsController < UserCalendarController

        include Decidim::VolunteeringPlat::Paginable

        helper UserCalendar::EventsHelper

        def index
          enforce_permission_to(:enter, :calendar, application:)
          @calendar_events = paginate(query)
        end

        def show
          enforce_permission_to(:enter, :calendar_event, application:, offer_event_block: event_block)
        end

        def event_block
          @event_block ||= Decidim::Volunteering::Offers::OfferEventBlock.find_by(id: params[:block_id])
        end

        private

        def per_page = 20

        def query
          @query ||= Decidim::Volunteering::Accounts::UserCalendarPastEventsQuery.new(application).query
        end
      end
    end
  end
end
