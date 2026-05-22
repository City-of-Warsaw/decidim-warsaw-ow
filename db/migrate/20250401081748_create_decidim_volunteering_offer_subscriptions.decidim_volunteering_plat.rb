# This migration comes from decidim_volunteering_plat (originally 20250327161801)
class CreateDecidimVolunteeringOfferSubscriptions < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_subscriptions do |t|
      t.string :offer_type, null: false
      t.string :districts, array: true
      t.string :confirmation_token
      t.string :unsubscribe_token
      t.datetime :confirmed_at

      t.references :decidim_volunteering_offer_subscriber, null: false, foreign_key: true, index: { name: "index_decidim_offer_subscription_on_decidim_offer_subscriber" }
      t.references :decidim_organization, null: false, foreign_key: true, index: { name: "index_decidim_offer_subscription_on_decidim_organization" }

      t.timestamps
    end
  end
end
