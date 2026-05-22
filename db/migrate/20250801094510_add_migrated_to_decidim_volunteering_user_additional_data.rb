class AddMigratedToDecidimVolunteeringUserAdditionalData < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_user_additional_data, :migrated, :boolean, default: false, null: true
  end
end
