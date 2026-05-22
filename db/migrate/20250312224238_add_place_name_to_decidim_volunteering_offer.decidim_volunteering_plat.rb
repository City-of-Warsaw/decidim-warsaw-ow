# This migration comes from decidim_volunteering_plat (originally 20250312221109)
class AddPlaceNameToDecidimVolunteeringOffer < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offers, :place_name, :string
  end
end
