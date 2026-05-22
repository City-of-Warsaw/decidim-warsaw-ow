class CreateDecidimVolunteeringOffersCategories < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offers_categories, primary_key: false do |t|
      t.belongs_to :decidim_volunteering_offer, index: false, foreign_key: true, class_name: "Decidim::Volunteering::Offers::Offer"
      t.belongs_to :decidim_volunteering_offer_category, index: false, foreign_key: true, class_name: "Decidim::Volunteering::Offers::OfferCategory"
    end

    add_index :decidim_volunteering_offers_categories,
              [:decidim_volunteering_offer_id, :decidim_volunteering_offer_category_id],
              name: "idx_decidim_volunteering_offers_categories"
  end
end
