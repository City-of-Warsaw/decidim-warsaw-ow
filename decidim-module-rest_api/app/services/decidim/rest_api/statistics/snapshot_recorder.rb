# frozen_string_literal: true

module Decidim
  module RestApi
    module Statistics
      # Freezes the statistics of finished days. Sidekiq-cron does not make up for missed runs,
      # so every run also fills the days missing since the last snapshot. Existing days are never
      # overwritten: after records are deleted a recalculation would lower numbers already reported.
      class SnapshotRecorder
        def initialize(organization)
          @organization = organization
        end

        # from - first day to fill, defaults to the day after the last snapshot.
        def call(from: nil)
          yesterday = Statistics.today(@organization) - 1
          last_day = snapshots.maximum(:day)
          first_day = from || (last_day ? last_day + 1 : yesterday)
          return if first_day > yesterday

          StatisticsSnapshot.transaction do
            PublishedOffers.new(@organization).register!(first_day.in_time_zone(@organization.time_zone))

            (first_day..yesterday).each do |day|
              next if snapshots.exists?(day:)

              # Status based metrics are known only for the day that has just ended.
              snapshots.create!(day:, **Calculator.new(@organization, day, current_states: day == yesterday).call)
            end
          end
        end

        private

        def snapshots
          StatisticsSnapshot.where(organization: @organization)
        end
      end
    end
  end
end
