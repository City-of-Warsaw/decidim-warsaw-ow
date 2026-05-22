# This migration comes from decidim_volunteering_plat (originally 20250616132030)
class CreateEventApplications < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_event_applications do |t|
      t.references :decidim_user, null: false, foreign_key: true, index: { name: 'idx_event_applications_on_user_id' }  
      t.references :decidim_volunteering_event, null: false, foreign_key: true, index: { name: 'idx_event_applications_on_event_id' }
      t.string :first_name
      t.string :last_name  
      t.string :organization_name
      t.string :email
      t.string :telephone_number
      t.integer :age
      t.timestamps
    end
  end
end
