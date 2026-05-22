class CreateDecidimVolunteeringOfferApplicationNote < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_application_notes do |t|
      t.references :decidim_volunteering_offer_application, null: false, foreign_key: true, index: { name: "idx_app_notes_on_app_id" }
      t.text :note
      t.timestamps
    end
  end
end
