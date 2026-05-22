class AddAddressDistrictToDecidimVolunteeringOffer < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offers, :address_district, :string
  end
end
