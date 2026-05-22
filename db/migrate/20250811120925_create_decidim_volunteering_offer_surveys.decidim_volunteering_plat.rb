# This migration comes from decidim_volunteering_plat (originally 20250811120819)
class CreateDecidimVolunteeringOfferSurveys < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_surveys do |t|
      t.jsonb :metadata, default: {}
      t.references :decidim_volunteering_offer,
                   null: false,
                   foreign_key: true,
                   index: { name: "index_decidim_volunteering_offer_surveys_on_offer_id" }
      t.references :decidim_user,
                   null: false,
                   foreign_key: true,
                   index: { name: "index_decidim_volunteering_offer_surveys_on_user_id" }
      t.references :decidim_organization,
                   foreign_key: true,
                   index: { name: "index_decidim_volunteering_offer_surveys_on_organization" }
      t.timestamps
    end
  end
end
