# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class OrganizationActiveEvents < Decidim::Query

        def initialize(organization)
          @organization = organization
        end

        def query
          Decidim::Volunteering::Event
            .where(organization: @organization)
            .where("event_end_date >= :current_date AND event_status = :status", current_date: Time.zone.today, status: Event::EVENT_STATUS_ACTIVE)
            .order(created_at: :desc)
        end
      end
    end
  end
end
