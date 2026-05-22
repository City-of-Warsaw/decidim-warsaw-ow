# This migration comes from decidim_volunteering_plat (originally 20250314111053)
class AddOnlineAndInPersonColumnsToDecidimVolunteeringEvents < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_events, :online, :boolean, default: false
    add_column :decidim_volunteering_events, :in_person, :boolean, default: false
  end
end
