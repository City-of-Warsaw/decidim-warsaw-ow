# This migration comes from decidim_volunteering_plat (originally 20250320214108)
class CreateDecidimVolunteeringOfferApplications < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_applications do |t|
      t.string :first_name
      t.string :last_name
      t.string :birth_date
      t.string :pesel
      t.string :phone_number
      t.string :email
      t.string :street_name
      t.string :building_no
      t.string :apartment_no
      t.string :postal_code
      t.string :city
      t.string :passport_number
      t.string :residence_card_number
      t.string :application_status
      t.string :application_type
      t.string :offer_positions
      t.string :contact_first_name
      t.string :contact_last_name
      t.string :contact_phone_no
      t.string :contact_email
      t.string :institution_name
      t.integer :group_size
      t.integer :group_volunteer_min_age
      t.integer :group_volunteer_max_age

      t.references :decidim_user,
                   null: false,
                   foreign_key: true,
                   index: { name: "idx_volunteering_offer_applications_on_decidim_user"}

      t.belongs_to :decidim_volunteering_offer,
                   class_name: "Decidim::Volunteering:Offer",
                   null: false, foreign_key: true,
                   index: { name: "idx_volunteering_offer_applications_on_volunteering_offer" }

      t.timestamps
    end
  end
end
