# This migration comes from decidim_volunteering_plat (originally 20250205094109)
class CreateDecidimVolunteeringInstitutions < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_institutions do |t|
      t.string :name
      t.string :short_name
      t.string :institution_type
      t.string :nip
      t.string :krs
      t.string :regon
      t.string :registration_number
      t.string :registration_authority
      t.string :description
      t.string :street_name
      t.string :building_no
      t.string :apartment_no
      t.string :postal_code
      t.string :city
      t.string :email
      t.string :phone_number
      t.string :website
      t.string :logo
      t.string :status
      t.integer :validation_rejects_count
      t.datetime :verified_at
      t.belongs_to :decidim_organization, class_name: "Decidim::Organization", null: false, foreign_key: true,
                   index: { name: "index_decidim_volunteering_institution_on_decidim_organization"}

      t.timestamps
    end
  end
end
