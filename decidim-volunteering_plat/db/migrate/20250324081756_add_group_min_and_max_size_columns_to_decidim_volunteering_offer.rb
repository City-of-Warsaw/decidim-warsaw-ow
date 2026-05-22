class AddGroupMinAndMaxSizeColumnsToDecidimVolunteeringOffer < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offers, :group_min_size, :integer
    add_column :decidim_volunteering_offers, :group_max_size, :integer
  end
end
