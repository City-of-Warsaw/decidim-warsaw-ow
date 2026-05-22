# This migration comes from decidim_volunteering_plat (originally 20260206102136)
class AddRegisteredAsAdultColumnToDecidimVolunteeringUserAdditionalData < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_user_additional_data, :registered_as_adult, :boolean
  end
end
