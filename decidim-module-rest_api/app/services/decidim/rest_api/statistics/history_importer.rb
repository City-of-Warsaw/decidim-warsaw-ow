# frozen_string_literal: true

module Decidim
  module RestApi
    module Statistics
      # Loads statistics of the period before daily counting started.
      #
      # Two kinds of rows exist. Reported rows hold the values that were sent to the client every month:
      # they are the reference and are written as they are. Calculated rows come from
      # scripts/statistics/history_backfill.sql: they only fill values that are still empty, so they can
      # never change a reported value, however often they are loaded.
      class HistoryImporter
        def initialize(organization)
          @organization = organization
        end

        # rows     - hashes with "day" and metric names as keys
        # reported - true for the values sent to the client, false for values calculated afterwards
        # last_day - calculated rows after this day are skipped: that period belongs to the nightly job
        def call(rows, reported:, last_day: nil)
          StatisticsSnapshot.transaction do
            rows.each do |row|
              day = Date.iso8601(row["day"])
              next if last_day && day > last_day

              snapshot = StatisticsSnapshot.find_or_initialize_by(organization: @organization, day:)
              values = row.to_h.slice(*StatisticsSnapshot::METRICS).compact_blank
              values = values.select { |metric, _| snapshot[metric].nil? } unless reported
              snapshot.update!(values)
            end
          end
        end
      end
    end
  end
end
