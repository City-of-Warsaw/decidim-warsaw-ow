# This migration comes from decidim_volunteering_plat (originally 20250212113805)
class AddVisitsCounterToDecidimVolunteeringOffers < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offers, :visits, :integer, null: false, default: 0
  end
end
