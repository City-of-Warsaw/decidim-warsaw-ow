# This migration comes from decidim_volunteering_plat (originally 20250328131040)
class CreateDecidimVolunteeringOfferSubscriptionCategories < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_subscription_categories do |t|
      t.references :decidim_volunteering_offer_subscription, foreign_key: true, index: { name: "idx_offer_subscription_categories_on_offer_subscription" }
      t.references :decidim_volunteering_offer_category, foreign_key: true, index: { name: "idx_offer_subscription_categories_on_offer_category" }
      t.timestamps
    end
  end
end
