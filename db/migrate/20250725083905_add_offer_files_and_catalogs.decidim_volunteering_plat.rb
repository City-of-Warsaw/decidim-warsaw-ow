# This migration comes from decidim_volunteering_plat (originally 20250725081619)
class AddOfferFilesAndCatalogs < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_catalogs do |t|
      t.string :name
      t.integer :added_by
      t.references :decidim_volunteering_offer, foreign_key: { to_table: :decidim_volunteering_offers }, index: { name: 'idx_offer_catalogs_on_offer_id' }

      t.timestamps
    end

    create_table :decidim_volunteering_offer_files do |t|
      t.string :name
      t.references :added_by, foreign_key: { to_table: :decidim_users }, index: { name: 'idx_offer_files_on_added_by_id' }
      t.references :decidim_volunteering_catalog, foreign_key: { to_table: :decidim_volunteering_offer_catalogs }, index: { name: 'idx_offer_files_on_catalog_id' }, null: true
      t.references :decidim_volunteering_offer, foreign_key: { to_table: :decidim_volunteering_offers }, index: { name: 'idx_offer_files_on_offer_id' }
      t.jsonb :share

      t.timestamps
    end
  end
end
