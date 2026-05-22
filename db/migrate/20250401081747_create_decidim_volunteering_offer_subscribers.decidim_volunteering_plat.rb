# This migration comes from decidim_volunteering_plat (originally 20250327151801)
class CreateDecidimVolunteeringOfferSubscribers < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_subscribers do |t|
      t.string :email
      t.references :decidim_user, null: false, foreign_key: true, index: { name: "index_decidim_offer_subscription_on_decidim_user" }
      t.timestamps
    end
  end
end
