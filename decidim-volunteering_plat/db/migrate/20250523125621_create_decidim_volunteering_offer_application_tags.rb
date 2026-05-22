class CreateDecidimVolunteeringOfferApplicationTags < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_application_tags do |t|
      t.references :decidim_volunteering_offer_application, 
                   null: false, 
                   foreign_key: { to_table: :decidim_volunteering_offer_applications }, 
                   index: { name: "index_app_tags_on_app_id" }
      t.references :decidim_volunteering_offer_tag, 
                   null: false, 
                   foreign_key: { to_table: :decidim_volunteering_offer_tags }, 
                   index: { name: "index_app_tags_on_tag_id" }
      t.timestamps
    end

    add_index :decidim_volunteering_offer_application_tags, 
              [:decidim_volunteering_offer_application_id, :decidim_volunteering_offer_tag_id], 
              unique: true, 
              name: "index_app_tags_unique"
  end
end
