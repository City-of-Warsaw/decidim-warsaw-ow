# This migration comes from decidim_bulletin (originally 20250722112015)
class CreateDecidimBulletinEmailServers < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_bulletin_email_servers do |t|
      t.string :name
      t.string :server
      t.integer :port
      t.string :domain
      t.string :authentication, default: "plain"
      t.string :username
      t.string :encrypted_password
      t.boolean :secure
      t.boolean :use_start_tls
      t.string :from_name
      t.string :from_email

      t.timestamps
    end
    add_index :decidim_bulletin_email_servers, :name, unique: true
  end
end
