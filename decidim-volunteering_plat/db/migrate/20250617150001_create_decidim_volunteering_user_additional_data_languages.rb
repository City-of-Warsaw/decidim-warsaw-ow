class CreateDecidimVolunteeringUserAdditionalDataLanguages < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_user_additional_data_languages do |t|
      t.references :decidim_volunteering_user_additional_data, null: false, foreign_key: true, index: { name: "idx_user_data_languages_on_user_data_id" }
      t.references :decidim_volunteering_language, null: false, foreign_key: true, index: { name: "idx_user_data_languages_on_language_id" }
      t.references :decidim_volunteering_language_proficiency_level, null: false, foreign_key: true, index: { name: "idx_user_data_languages_on_proficiency_level_id" }

      t.timestamps
    end

    add_index :decidim_volunteering_user_additional_data_languages, 
              [:decidim_volunteering_user_additional_data_id, :decidim_volunteering_language_id], 
              unique: true, 
              name: "idx_unique_user_data_language"
  end
end
