# This migration comes from decidim_volunteering_plat (originally 20250404114706)
class AddRejectReasonToDecidimVolunteeringOffers < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offers, :reject_reason, :string
  end
end
