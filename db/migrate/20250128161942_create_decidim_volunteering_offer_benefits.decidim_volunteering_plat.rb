# This migration comes from decidim_volunteering_plat (originally 20250116143147)
class CreateDecidimVolunteeringOfferBenefits < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_benefits do |t|
      t.belongs_to :decidim_volunteering_offer, foreign_key: true, index: { name: "decidim_volunt_offer_benefits_on_volunt_offer_id" }
      t.jsonb :title

      t.timestamps
    end
  end
end
