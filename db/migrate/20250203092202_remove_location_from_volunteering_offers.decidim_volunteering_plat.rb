# This migration comes from decidim_volunteering_plat (originally 20250203101900)
class RemoveLocationFromVolunteeringOffers < ActiveRecord::Migration[7.0]
  def change
    remove_column :decidim_volunteering_offers, :location, :jsonb
  end
end
