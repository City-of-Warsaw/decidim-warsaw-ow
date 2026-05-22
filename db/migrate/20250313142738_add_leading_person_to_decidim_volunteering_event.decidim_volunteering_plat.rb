# This migration comes from decidim_volunteering_plat (originally 20250313142720)
class AddLeadingPersonToDecidimVolunteeringEvent < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_events, :leading_person, :string
  end
end
