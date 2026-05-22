# This migration comes from decidim_volunteering_plat (originally 20250221112155)
class AddVisitsCounterToDecidimVolunteeringEvents < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_events, :visits, :integer, null: false, default: 0
  end
end
