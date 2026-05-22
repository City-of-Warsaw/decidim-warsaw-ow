# This migration comes from decidim_volunteering_plat (originally 20250401223423)
class AddRejectionsCountToDecidimVolunteeringOffers < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offers, :rejections_count, :integer, default: 0
  end
end
