# This migration comes from decidim_volunteering_plat (originally 20250414135035)
class AddStatusToDecidimVolunteeringOfferApplications < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offer_applications, :status, :string, index: true
  end
end
