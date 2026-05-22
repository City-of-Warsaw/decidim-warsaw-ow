class AddClosedAtToDecidimVolunteeringOfferSurveys < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offer_surveys, :finished_at, :datetime
  end
end
