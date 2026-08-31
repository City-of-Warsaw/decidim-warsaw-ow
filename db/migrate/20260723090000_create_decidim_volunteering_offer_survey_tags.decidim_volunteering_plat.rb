# This migration comes from decidim_volunteering_plat (originally 20260723090000)
# frozen_string_literal: true

class CreateDecidimVolunteeringOfferSurveyTags < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_survey_tags do |t|
      t.references :decidim_volunteering_offer_survey,
                   foreign_key: true,
                   null: false,
                   index: { name: "idx_offer_survey_tags_on_survey" }
      t.references :decidim_volunteering_offer_tag,
                   foreign_key: true,
                   null: false,
                   index: { name: "idx_offer_survey_tags_on_tag" }
      t.timestamps

      t.index [:decidim_volunteering_offer_survey_id, :decidim_volunteering_offer_tag_id],
              unique: true,
              name: "idx_offer_survey_tags_unique"
    end
  end
end
