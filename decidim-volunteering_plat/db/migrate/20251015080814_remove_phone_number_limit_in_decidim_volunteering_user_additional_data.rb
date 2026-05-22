class RemovePhoneNumberLimitInDecidimVolunteeringUserAdditionalData < ActiveRecord::Migration[7.0]
  def change
    change_column :decidim_volunteering_user_additional_data, :phone_number, :string, :limit => nil
  end
end
