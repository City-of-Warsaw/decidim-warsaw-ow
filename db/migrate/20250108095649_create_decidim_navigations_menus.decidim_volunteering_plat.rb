# This migration comes from decidim_volunteering_plat (originally 20241210160819)
class CreateDecidimNavigationsMenus < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_navigations_menus do |t|
      t.jsonb :title
      t.boolean :show_in_header
      t.boolean :show_in_footer
      t.references :decidim_organization, null: false, foreign_key: true, index: { name: "index_decidim_menus_on_decidim_organization" }
      t.references :decidim_user, null: false, foreign_key: true, index: { name: "index_decidim_menus_on_decidim_user" }

      t.timestamps
    end
  end
end
