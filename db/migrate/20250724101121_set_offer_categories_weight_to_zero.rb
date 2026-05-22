class SetOfferCategoriesWeightToZero < ActiveRecord::Migration[7.0]
  def change
    execute "UPDATE decidim_volunteering_offer_categories SET weight = 0"
    execute "UPDATE decidim_volunteering_offer_categories SET weight = 10 WHERE category_name = 'other'"
  end
end
