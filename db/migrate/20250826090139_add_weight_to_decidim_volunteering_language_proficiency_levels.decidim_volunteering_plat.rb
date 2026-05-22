# This migration comes from decidim_volunteering_plat (originally 20250826085938)
class AddWeightToDecidimVolunteeringLanguageProficiencyLevels < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_language_proficiency_levels, :weight, :integer, default: 0
  end
end
