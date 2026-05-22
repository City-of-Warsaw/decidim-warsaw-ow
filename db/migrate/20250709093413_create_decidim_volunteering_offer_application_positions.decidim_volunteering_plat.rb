# This migration comes from decidim_volunteering_plat (originally 20250709093125)
class CreateDecidimVolunteeringOfferApplicationPositions < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_application_positions do |t|

      t.belongs_to :decidim_volunteering_offer_application,
                   null: false,
                   foreign_key: true,
                   index: { name: "index_decidim_offer_application_positions_on_offer_application" }
      t.belongs_to :decidim_volunteering_offer_position,
                   null: false,
                   foreign_key: true,
                   index: { name: "index_decidim_offer_application_positions_on_offer_position" }

      t.timestamps
    end

    add_index :decidim_volunteering_offer_application_positions,
              [:decidim_volunteering_offer_application_id, :decidim_volunteering_offer_position_id],
              unique: true,
              name: "index_unique_offer_application_positions"
  end
end
