# This migration comes from decidim_volunteering_plat (originally 20250813140515)
class CreateDecidimVolunteeringOfferSurveyPositions < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_survey_positions do |t|
      t.references :decidim_volunteering_offer_survey,
                   foreign_key: true,
                   null: false,
                   index: { name: "idx_offer_survey_positions_on_survey" }
      t.references :decidim_volunteering_offer_position,
                   foreign_key: true,
                   null: false,
                   index: { name: "idx_offer_survey_positions_on_position" }
      t.timestamps
    end
  end
end
