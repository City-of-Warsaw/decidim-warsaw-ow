class AddCategoryNameToDecidimVolunteeringOfferCategories < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offer_categories, :category_name, :string
  end
end
