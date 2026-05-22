# This migration comes from decidim_volunteering_plat (originally 20250708141934)
class CreateDecidimVolunteeringOrganizerPraise < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_organizer_praises do |t|
      t.references :decidim_user, null: false, foreign_key: true, index: { name: "index_organizer_praises_on_user_id" }
      t.references :decidim_volunteering_offer, 
                   null: false, 
                   foreign_key: { to_table: :decidim_volunteering_offers }, 
                   index: { name: "index_organizer_praises_on_offer_id" }
      t.timestamps
    end 
  end
end
