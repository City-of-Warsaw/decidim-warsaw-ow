class CreateDecidimVolunteeringLanguages < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_languages do |t|
      t.string :language, nil: false

      t.timestamps
    end
  end
end
