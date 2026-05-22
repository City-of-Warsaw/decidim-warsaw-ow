# This migration comes from decidim_volunteering_plat (originally 20250611211051)
class AddIsAdultToUser < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_user_additional_data, :is_adult, :boolean, null: false, default: false
  end
end
