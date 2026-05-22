# This migration comes from decidim_volunteering_plat (originally 20250716093342)
class AddLeadToDecidimVolunteeringNews < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_news, :lead, :jsonb
  end
end
