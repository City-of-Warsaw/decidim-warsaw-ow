# This migration comes from decidim_volunteering_plat (originally 20250324124154)
class CreateDecidimVolunteeringOfferApplicationLanguages < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_application_languages do |t|
      t.references :decidim_volunteering_language,
                   null: false,
                   foreign_key: true,
                   index: { name: "idx_offer_app_language_on_volunteering_language" }
      t.references :decidim_volunteering_language_proficiency_level,
                   null: false,
                   foreign_key: true,
                   index: { name: "idx_offer_app_language_level_on_volunteering_language_level" }

      t.belongs_to :decidim_volunteering_offer_application,
                   class_name: "Decidim::Volunteering::Offers::OfferApplication",
                   null: false, foreign_key: true,
                   index: { name: "idx_offer_application_languages_on_offer_application" }

      t.timestamps
    end
  end
end
