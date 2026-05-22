class AddRejectionsCountToDecidimVolunteeringOffers < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offers, :rejections_count, :integer, default: 0
  end
end
