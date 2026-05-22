class CreateDecidimVolunteeringLanguageProficiencyLevels < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_language_proficiency_levels do |t|
      t.string :level, nil: false

      t.timestamps
    end
  end
end
