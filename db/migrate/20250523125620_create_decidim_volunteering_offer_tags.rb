class CreateDecidimVolunteeringOfferTags < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_tags do |t|
      t.string :name, null: false
      t.references :decidim_volunteering_offer, 
                   null: false, 
                   foreign_key: { to_table: :decidim_volunteering_offers }, 
                   index: { name: "index_offer_tags_on_offer_id" }
      t.timestamps
    end

    add_index :decidim_volunteering_offer_tags, 
              [:decidim_volunteering_offer_id, :name],
              unique: true,
              name: "index_offer_tags_on_offer_and_name"
  end
end
