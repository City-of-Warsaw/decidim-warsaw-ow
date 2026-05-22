# This migration comes from decidim_volunteering_plat (originally 20251106083233)
class AddShareToDecidimVolunteeringOfferCatalogs < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offer_catalogs, :share, :jsonb, default: {}
  end
end
