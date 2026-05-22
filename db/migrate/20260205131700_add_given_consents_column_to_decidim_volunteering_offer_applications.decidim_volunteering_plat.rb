# This migration comes from decidim_volunteering_plat (originally 20260205131612)
class AddGivenConsentsColumnToDecidimVolunteeringOfferApplications < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offer_applications, :given_consents, :jsonb, null: false, default: {}
  end
end
