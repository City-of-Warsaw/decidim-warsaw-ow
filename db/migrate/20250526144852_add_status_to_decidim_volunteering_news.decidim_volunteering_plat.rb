# This migration comes from decidim_volunteering_plat (originally 20250526144813)
class AddStatusToDecidimVolunteeringNews < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_news, :status, :string, index: true
  end
end
