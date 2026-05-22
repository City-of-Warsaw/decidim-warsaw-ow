class AddWeightToDecidimVolunteeringLanguages < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_languages, :weight, :integer, default: 0
  end
end
