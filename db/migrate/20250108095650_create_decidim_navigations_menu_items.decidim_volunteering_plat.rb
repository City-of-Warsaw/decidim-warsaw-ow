# This migration comes from decidim_volunteering_plat (originally 20241211123233)
class CreateDecidimNavigationsMenuItems < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_navigations_menu_items do |t|
      t.jsonb :title
      t.string :url
      t.boolean :external_link, default: false
      t.integer :position, default: 0
      t.integer :decidim_menu_id, foreign_key: true, index: { name: "index_decidim_menu_items_on_decidim_menu" }
      t.integer :decidim_menu_item_parent_id, foreign_key: true, index: { name: "index_decidim_menu_items_parent_id_on_decidim_menu_items" }

      t.timestamps
    end
  end
end
