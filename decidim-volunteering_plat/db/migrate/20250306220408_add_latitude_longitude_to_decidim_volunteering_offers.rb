class AddLatitudeLongitudeToDecidimVolunteeringOffers < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offers, :latitude, :float
    add_column :decidim_volunteering_offers, :longitude, :float
  end
end
