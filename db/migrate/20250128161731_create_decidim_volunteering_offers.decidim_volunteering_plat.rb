# This migration comes from decidim_volunteering_plat (originally 20241219142931)
class CreateDecidimVolunteeringOffers < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offers do |t|
      t.belongs_to :organization, null: false

      t.jsonb :title
      t.jsonb :description
      t.string :registration_method
      t.string :registration_extra_data
      t.string :recipients, array: true, default: []
      t.string :offer_types, array: true, default: []
      t.datetime :visibility_start_date
      t.datetime :visibility_end_date
      t.string :engagement_time
      t.jsonb :engagement_time_guidelines
      t.boolean :positions_enabled, default: false
      t.string :location_type
      t.text :address_street
      t.text :address_number
      t.text :address_premises
      t.text :address_postal_code
      t.text :address_city
      t.string :districts, array: true, default: []
      t.jsonb :location
      t.string :volunteer_age
      t.string :volunteer_benefits, array: true, default: []
      t.string :contact_email
      t.string :contact_phone_number
      t.string :recruitment_method
      t.string :publication_method
      t.string :modules, array: true, default: []

      t.timestamps
    end
  end
end
