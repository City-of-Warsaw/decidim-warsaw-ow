# This migration comes from decidim_volunteering_plat (originally 20250525162600)
class AddDecidimVolunteeringOfferParentIdToDecidimVolunteeringOffers < ActiveRecord::Migration[7.0]
  def change
    add_reference :decidim_volunteering_offers,
                  :decidim_volunteering_offer_parent,
                  foreign_key: { to_table: :decidim_volunteering_offers }, index: { name: "decidim_volunteering_offer_parent_id" }
  end
end
