# This migration comes from decidim_volunteering_plat (originally 20250306220408)
class AddLatitudeLongitudeToDecidimVolunteeringOffers < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offers, :latitude, :float
    add_column :decidim_volunteering_offers, :longitude, :float
  end
end
