# This migration comes from decidim_volunteering_plat (originally 20250401223008)
class AddStatusToDecidimVolunteeringOffers < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offers, :status, :string, index: true
  end
end
