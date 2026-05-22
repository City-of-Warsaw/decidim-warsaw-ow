# frozen_string_literal: true

class AddLastActivatedAtToDecidimVolunteeringOffers < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offers, :last_activated_at, :datetime
    add_index :decidim_volunteering_offers, :last_activated_at
  end
end
