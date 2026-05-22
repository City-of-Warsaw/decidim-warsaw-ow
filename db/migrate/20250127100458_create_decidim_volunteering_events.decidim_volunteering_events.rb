# This migration comes from decidim_volunteering_events (originally 20250119101617)
class CreateDecidimVolunteeringEvents < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_events do |t|
      t.jsonb :title, null: false
      t.jsonb :description
      t.string :event_image
      t.datetime :event_start_date, null: false
      t.datetime :event_end_date, null: false
      t.datetime :registration_start_date, null: false
      t.datetime :registration_end_date, null: false
      t.string :registration_method, null: false
      t.string :registration_extra_data
      t.integer :capacity
      t.string :age
      t.string :location_type
      t.string :street_name
      t.string :building_no
      t.string :apartment_no
      t.string :postal_code
      t.string :city
      t.string :districts, array: true, default: []
      t.string :categories, array: true, default: []
      t.string :recipients, array: true, default: []
      t.string :sponsorships, array: true, default: []
      t.string :external_resource_url
      t.string :external_resource_embed_code
      t.float :latitude
      t.float :longitude
      t.datetime :published_at

      t.integer :decidim_organization_id,
                foreign_key: true,
                index: { name: "index_decidim_events_on_decidim_organization_id" }

      t.integer :decidim_user_id,
                foreign_key: true,
                index: { name: "index_decidim_events_on_decidim_user_id" }

      t.timestamps
    end
  end
end
