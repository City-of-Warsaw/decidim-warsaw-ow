# This migration comes from decidim_volunteering_plat (originally 20250203125619)
class CreateDecidimVolunteeringUserAdditionalData < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_user_additional_data do |t|
      t.string :first_name
      t.string :last_name
      t.string :pesel, limit: 11
      t.date :birth_date
      t.string :phone_number, limit: 11
      t.string :street_name
      t.string :building_no
      t.string :apartment_no
      t.string :postal_code, limit: 5
      t.string :city
      t.string :passport_number
      t.string :residence_card_number
      t.string :certificates
      t.string :identification_photo

      t.belongs_to :decidim_user, class_name: "Decidim::User", index: { name: "index_decidim_user_additional_data_on_decidim_user" }, foreign_key: true, null: false
      t.belongs_to :decidim_organization, class_name: "Decidim::Organization", index: { name: "index_decidim_user_additional_data_on_decidim_organization" }, foreign_key: true, null: false

      t.timestamps
    end

    add_index :decidim_volunteering_user_additional_data, [:decidim_user_id, :decidim_organization_id], unique: true, name: "decidim_user_additional_data_unique"
  end
end
