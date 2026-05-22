# This migration comes from decidim_volunteering_plat (originally 20250408085545)
class CreateDecidimVolunteeringOfferVersions < ActiveRecord::Migration[7.0]

  TEXT_BYTES = 1_073_741_823

  def change
    create_table :decidim_volunteering_offer_versions do |t|
      t.string :item_type, null: false
      t.integer :item_id, null: false
      t.string :event, null: false
      t.string :whodunnit
      t.jsonb :object
      t.jsonb :full_object
      t.text :object_changes, limit: TEXT_BYTES

      t.datetime :created_at
    end

    add_index :decidim_volunteering_offer_versions, [:item_type, :item_id], name: "idx_decidim_volunteering_offer_versions_on_item_type_on_item_id"
  end
end
