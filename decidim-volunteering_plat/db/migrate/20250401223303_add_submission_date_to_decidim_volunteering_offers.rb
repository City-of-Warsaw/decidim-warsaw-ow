class AddSubmissionDateToDecidimVolunteeringOffers < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offers, :submission_date, :datetime
  end
end
