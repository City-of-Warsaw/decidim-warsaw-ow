# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class OrganizationArchivedEvents < Decidim::Query

        def initialize(user)
          @user = user
        end

        def query
          base_query = Decidim::Volunteering::Event
            .where(organization: @user.organization)
            .where("event_end_date < :current_date OR event_status != :status", current_date: Time.zone.today, status: Event::EVENT_STATUS_ACTIVE)
            .order(created_at: :desc)
          base_query = base_query.where(user: @user) unless @user.admin?
          base_query
        end
      end
    end
  end
end
