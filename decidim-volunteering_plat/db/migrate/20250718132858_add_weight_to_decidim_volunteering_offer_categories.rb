class AddWeightToDecidimVolunteeringOfferCategories < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offer_categories, :weight, :integer, default: 0
  end
end
