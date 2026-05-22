# This migration comes from decidim_volunteering_plat (originally 20250424122554)
class CreateDecidimVolunteeringNews < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_news do |t|
      t.jsonb :title
      t.jsonb :body
      t.string :slug
      t.datetime :published_at
      t.datetime :visibility_start_date
      t.datetime :visibility_end_date
      t.boolean :deleted, null: false, default: false
      t.integer :decidim_author_id, index: true
      t.jsonb :meta_title
      t.jsonb :meta_description
      t.references :decidim_organization,
                   null: false,
                   foreign_key: true,
                   index: { name: "idx_decidim_volunteering_news_on_decidim_organization"}

      t.timestamps
    end
  end
end
