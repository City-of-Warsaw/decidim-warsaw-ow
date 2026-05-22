# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class RecommendedEvents < Decidim::Query

        def initialize(organization, event, limit = 6)
          @organization = organization
          @event = event
          @limit = limit
        end

        def query
          Decidim::Volunteering::Events::OrganizationActiveEvents
            .new(@organization).query
            .where(recipients: @event.recipients)
            .where.not(id: @event.id)
            .where("registration_start_date <= :current_date AND registration_end_date >= :current_date", current_date: Time.zone.now)
            .order(event_start_date: :asc)
            .limit(@limit)
        end
      end
    end
  end
end
