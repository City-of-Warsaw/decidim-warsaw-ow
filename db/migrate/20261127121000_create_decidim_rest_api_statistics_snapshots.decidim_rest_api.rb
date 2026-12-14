# This migration comes from decidim_rest_api (originally 20261127120000)
# frozen_string_literal: true

class CreateDecidimRestApiStatisticsSnapshots < ActiveRecord::Migration[7.0]
  METRICS = %w(
    users_total volunteers_total coordinators_total
    organizers_total organizers_active organizers_with_active_offers
    offers_active offers_published_cumulative
    events_active events_archived offer_events_active offer_events_finished
    users_new volunteers_new coordinators_new organizers_new
    offers_new offers_published_new events_new offer_events_new
  ).freeze

  def change
    create_table :decidim_rest_api_statistics_snapshots do |t|
      t.references :decidim_organization, null: false, index: false
      t.date :day, null: false
      # Every metric is nullable: historical rows hold only the values that were reported at the time.
      METRICS.each { |metric| t.integer metric }
      t.timestamps
    end

    add_index :decidim_rest_api_statistics_snapshots, [:decidim_organization_id, :day],
              unique: true, name: "idx_rest_api_statistics_snapshots_on_organization_and_day"
  end
end
