class AddShareToDecidimVolunteeringOfferCatalogs < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offer_catalogs, :share, :jsonb, default: {}
  end
end
