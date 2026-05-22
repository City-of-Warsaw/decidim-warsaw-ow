# This migration comes from decidim_volunteering_plat (originally 20241219142940)
class CreateDecidimVolunteeringOfferPositions < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_positions do |t|
      t.belongs_to :decidim_volunteering_offer, foreign_key: true, index: { name: "decidim_volunt_offer_positions_on_volunt_offer_id" }
      t.jsonb :title
      t.jsonb :description

      t.timestamps
    end
  end
end
