# frozen_string_literal: true

module Decidim
  module RestApi
    module Statistics
      # Scheduled shortly after midnight, freezes the statistics of the day that has just ended.
      class SnapshotJob < ApplicationJob
        queue_as :default

        def perform
          Decidim::Organization.find_each do |organization|
            # Without the seeded history the first frozen day would start the cumulative offers at 0
            next unless StatisticsSnapshot.exists?(organization:)

            SnapshotRecorder.new(organization).call
          end
        end
      end
    end
  end
end
