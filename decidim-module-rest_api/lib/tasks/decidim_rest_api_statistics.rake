# frozen_string_literal: true

require "csv"

namespace :decidim_rest_api do
  namespace :statistics do
    desc "Freeze statistics of finished days. FROM=YYYY-MM-DD fills missing days since that date."
    task snapshot: :environment do
      from = ENV["FROM"].presence&.then { |day| Date.iso8601(day) }

      Decidim::Organization.find_each do |organization|
        Decidim::RestApi::Statistics::SnapshotRecorder.new(organization).call(from:)
      end
    end

    desc "Load the values reported before daily counting started. IDS=path adds the offers already counted, " \
         "HISTORY=path adds the days calculated by scripts/statistics/history_backfill.sql."
    task seed: :environment do
      organization = ENV["ORGANIZATION_ID"].present? ? Decidim::Organization.find(ENV.fetch("ORGANIZATION_ID")) : Decidim::Organization.first
      importer = Decidim::RestApi::Statistics::HistoryImporter.new(organization)
      read = ->(path) { CSV.read(path, headers: true, col_sep: ";") }

      Decidim::RestApi::StatisticsSnapshot.transaction do
        reported = read.call(Decidim::RestApi::Engine.root.join("config/statistics_history.csv"))
        importer.call(reported, reported: true)
        # Daily counting starts on the day after the last reported value
        importer.call(read.call(ENV.fetch("HISTORY")), reported: false, last_day: Date.iso8601(reported["day"].max)) if ENV["HISTORY"].present?

        if ENV["IDS"].present?
          File.readlines(ENV.fetch("IDS"), chomp: true).map(&:strip).grep(/\A\d+\z/).each do |offer_id|
            Decidim::RestApi::StatisticsPublishedOffer.find_or_create_by!(organization:, offer_id:)
          end
        end
      end

      puts "Snapshots: #{Decidim::RestApi::StatisticsSnapshot.where(organization:).count}, " \
           "counted offers: #{Decidim::RestApi::StatisticsPublishedOffer.where(organization:).count}"
    end

    desc "Add the status based states exported from a dump before deployment (scripts/statistics/export_states_from_dump.sh). " \
         "FILE=path. Run it after the snapshot task has filled the days, it only fills empty values."
    task import_states: :environment do
      organization = ENV["ORGANIZATION_ID"].present? ? Decidim::Organization.find(ENV.fetch("ORGANIZATION_ID")) : Decidim::Organization.first
      rows = CSV.read(ENV.fetch("FILE"), headers: true, col_sep: ";")
      days = rows.map { |row| Date.iso8601(row["day"]) }
      # The snapshot task skips days that already have a row, so a row created here would lose its increments
      missing = days - Decidim::RestApi::StatisticsSnapshot.where(organization:, day: days).pluck(:day)
      abort "No snapshot for #{missing.join(", ")}. Run decidim_rest_api:statistics:snapshot first." if missing.any?

      Decidim::RestApi::Statistics::HistoryImporter.new(organization).call(rows, reported: false)
      puts "States added for #{days.join(", ")}"
    end
  end
end
