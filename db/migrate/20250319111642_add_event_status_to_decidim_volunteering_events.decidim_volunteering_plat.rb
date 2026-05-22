# This migration comes from decidim_volunteering_plat (originally 20250319111445)
class AddEventStatusToDecidimVolunteeringEvents < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_events, :event_status, :string
  end
end
