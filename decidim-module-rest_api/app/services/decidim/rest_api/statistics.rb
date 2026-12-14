# frozen_string_literal: true

module Decidim
  module RestApi
    module Statistics
      # The current day in the organization time zone. Jobs run in UTC, so Time.zone.today is not enough.
      def self.today(organization)
        Time.current.in_time_zone(organization.time_zone).to_date
      end

      # Statistics of the current, unfinished day. Calculated on request and never stored.
      def self.live_snapshot(organization)
        day = today(organization)
        last_day = StatisticsSnapshot.where(organization:).maximum(:day)
        pending_since = [last_day ? last_day + 1 : day, day].min.in_time_zone(organization.time_zone)

        StatisticsSnapshot.new(organization:, day:, **Calculator.new(organization, day, current_states: true, pending_since:).call)
      end
    end
  end
end
