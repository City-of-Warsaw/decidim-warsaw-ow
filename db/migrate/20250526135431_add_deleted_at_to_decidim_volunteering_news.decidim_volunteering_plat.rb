# This migration comes from decidim_volunteering_plat (originally 20250526135400)
class AddDeletedAtToDecidimVolunteeringNews < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_news, :deleted_at, :datetime, index: true
  end
end
