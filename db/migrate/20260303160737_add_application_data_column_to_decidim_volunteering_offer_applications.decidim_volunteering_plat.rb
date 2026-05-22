# This migration comes from decidim_volunteering_plat (originally 20260303160504)
class AddApplicationDataColumnToDecidimVolunteeringOfferApplications < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offer_applications, :application_data, :jsonb, default: {}
  end
end
