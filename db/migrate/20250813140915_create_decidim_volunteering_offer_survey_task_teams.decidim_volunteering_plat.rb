# This migration comes from decidim_volunteering_plat (originally 20250813140530)
class CreateDecidimVolunteeringOfferSurveyTaskTeams < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_survey_task_teams do |t|
      t.references :decidim_volunteering_offer_survey,
                   foreign_key: true,
                   null: false,
                   index: { name: "idx_offer_survey_task_teams_on_survey" }
      t.references :decidim_volunteering_offer_task_team,
                   foreign_key: true,
                   null: false,
                   index: { name: "idx_offer_survey_task_teams_on_task_team" }
      t.timestamps
    end
  end
end
