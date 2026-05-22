# This migration comes from decidim_volunteering_plat (originally 20250211100706)
class AddVolunteeringInstitutionToDecidimVolunteeringOffers < ActiveRecord::Migration[7.0]
  def change
    add_reference :decidim_volunteering_offers, :decidim_volunteering_institution, null: false, foreign_key: true, index: { name: "index_decidim_institution_id_on_decidim_volunteering_offer" }
  end
end
