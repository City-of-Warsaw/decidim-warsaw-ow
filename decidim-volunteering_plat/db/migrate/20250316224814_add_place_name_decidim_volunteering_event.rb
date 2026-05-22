class AddPlaceNameDecidimVolunteeringEvent < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_events, :place_name, :string
  end
end
