# This migration comes from decidim_volunteering_plat (originally 20250826085926)
class AddWeightToDecidimVolunteeringLanguages < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_languages, :weight, :integer, default: 0
  end
end
