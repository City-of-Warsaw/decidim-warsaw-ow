# This migration comes from decidim_volunteering_plat (originally 20250219140035)
class ChangeDecidimVolunteeringEventAgeColumnToInteger < ActiveRecord::Migration[7.0]
  def up
    change_column(:decidim_volunteering_events, :age, 'integer USING CAST(age AS integer)', limit: 1)
  end

  def down
    change_column(:decidim_volunteering_events, :age, :string)
  end
end
