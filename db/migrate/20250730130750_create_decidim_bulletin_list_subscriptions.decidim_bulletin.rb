# This migration comes from decidim_bulletin (originally 20250725211125)
class CreateDecidimBulletinListSubscriptions < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_bulletin_list_subscriptions do |t|
      t.references :bulletin_list, null: false, foreign_key: { to_table: :decidim_bulletin_lists }, index: { name: 'idx_bulletin_subscr_on_list_id' }
      t.references :user, null: true, foreign_key: { to_table: :decidim_users }, index: { name: 'idx_bulletin_subscr_on_user_id' }
      t.string :email, null: false
      t.boolean :gdpr_accepted, null: false, default: false
      t.datetime :unsubscribed_at

      t.timestamps
    end
    # Ensure unique subscription per email per list
    add_index :decidim_bulletin_list_subscriptions, [:bulletin_list_id, :email], unique: true, name: 'idx_bulletin_subscr_on_list_and_email'
    # Index for user lookups
    add_index :decidim_bulletin_list_subscriptions, :user_id, name: 'idx_bulletin_subscr_on_user'

  end
end