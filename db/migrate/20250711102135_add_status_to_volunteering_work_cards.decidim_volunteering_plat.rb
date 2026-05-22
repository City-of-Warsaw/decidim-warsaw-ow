# This migration comes from decidim_volunteering_plat (originally 20250711101918)
class AddStatusToVolunteeringWorkCards < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_work_cards, :status, :string, default: "draft"
    remove_column :decidim_volunteering_work_card_entries, :status
  end
end
