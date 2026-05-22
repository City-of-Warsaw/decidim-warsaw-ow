# This migration comes from decidim_volunteering_plat (originally 20250316224814)
class AddPlaceNameDecidimVolunteeringEvent < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_events, :place_name, :string
  end
end
