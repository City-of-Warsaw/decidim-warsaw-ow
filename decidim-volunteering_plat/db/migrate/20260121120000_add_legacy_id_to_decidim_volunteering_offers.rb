# frozen_string_literal: true

class AddLegacyIdToDecidimVolunteeringOffers < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offers, :legacy_id, :string
    add_index :decidim_volunteering_offers, :legacy_id, unique: true, where: "legacy_id IS NOT NULL"
  end
end
