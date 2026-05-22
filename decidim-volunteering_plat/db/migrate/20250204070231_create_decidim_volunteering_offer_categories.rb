class CreateDecidimVolunteeringOfferCategories < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_categories do |t|
      t.belongs_to :organization, null: false

      t.jsonb :title

      t.timestamps
    end
  end
end
