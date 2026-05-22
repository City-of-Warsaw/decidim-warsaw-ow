# This migration comes from decidim_volunteering_plat (originally 20250219220306)
class AddMainCategoryToDecidimVolunteeringEvents < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_events, :main_category, :string
  end
end
