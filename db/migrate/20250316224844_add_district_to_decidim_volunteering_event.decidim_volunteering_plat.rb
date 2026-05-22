# This migration comes from decidim_volunteering_plat (originally 20250316224707)
class AddDistrictToDecidimVolunteeringEvent < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_events, :district, :string
  end
end
