class AddApplicationDataColumnToDecidimVolunteeringOfferApplications < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offer_applications, :application_data, :jsonb, default: {}
  end
end
