# This migration comes from decidim_rest_api (originally 20261127120100)
# frozen_string_literal: true

class CreateDecidimRestApiStatisticsPublishedOffers < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_rest_api_statistics_published_offers do |t|
      t.references :decidim_organization, null: false, index: false
      # No foreign key on purpose: the entry must survive a hard delete of the offer.
      t.bigint :offer_id, null: false
      # NULL for offers already counted in the values reported before daily counting started.
      t.date :published_on
      t.timestamps
    end

    add_index :decidim_rest_api_statistics_published_offers, [:decidim_organization_id, :offer_id],
              unique: true, name: "idx_rest_api_statistics_published_offers_on_offer"
    add_index :decidim_rest_api_statistics_published_offers, [:decidim_organization_id, :published_on],
              name: "idx_rest_api_statistics_published_offers_on_day"
  end
end
