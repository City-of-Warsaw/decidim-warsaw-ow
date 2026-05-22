# This migration comes from decidim_bulletin (originally 20250729100200)
class CreateDecidimBulletinCampaigns < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_bulletin_campaigns do |t|
      t.references :bulletin_list, null: false, foreign_key: { to_table: :decidim_bulletin_lists }, index: { name: 'idx_bulletin_campaigns_on_list_id' }
      t.string :name, null: false
      t.string :subject, null: false
      t.string :body, null: false
      t.string :status, null: false

      t.timestamps
    end
  end
end