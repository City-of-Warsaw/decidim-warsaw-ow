# This migration comes from decidim_rest_api (originally 20260317130238)
class CreateDecidimRestApiApiKeys < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_rest_api_api_keys do |t|
      t.string :issued_to, null: false
      t.string :token_digest, null: false
      t.boolean :active, default: true, null: false
      t.datetime :last_used_at
      t.timestamps
    end

    add_index :decidim_rest_api_api_keys, :token_digest, unique: true
    add_index :decidim_rest_api_api_keys, :active
  end
end
