# This migration comes from decidim_volunteering_plat (originally 20250102114341)
class CreateDecidimVolunteeringOfferAdditionalRequirements < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_additional_requirements do |t|
      t.belongs_to :decidim_volunteering_offer, foreign_key: true, index: { name: "decidim_volunt_offer_add_req_on_volunt_offer_id" }
      t.jsonb :title

      t.timestamps
    end
  end
end
