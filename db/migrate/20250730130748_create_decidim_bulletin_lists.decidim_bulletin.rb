# This migration comes from decidim_bulletin (originally 20250722211125)
class CreateDecidimBulletinLists < ActiveRecord::Migration[7.0]
    def change
      create_table :decidim_bulletin_lists do |t|
        t.string :name
        t.jsonb :description, default: { pl: "", en: "" }
        t.boolean :is_system
        t.integer :email_server_id, foreign_key: true, index: { name: "index_email_server_id_on_bulletin_list" }
  
        t.timestamps

        t.index ["name"], name: "index_decidim_bulletin_list_on_name", unique: true

      end
    end
  end
  