class RemoveLocationFromVolunteeringOffers < ActiveRecord::Migration[7.0]
  def change
    remove_column :decidim_volunteering_offers, :location, :jsonb
  end
end
