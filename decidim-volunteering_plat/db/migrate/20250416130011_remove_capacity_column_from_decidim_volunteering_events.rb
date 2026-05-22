class RemoveCapacityColumnFromDecidimVolunteeringEvents < ActiveRecord::Migration[7.0]
  def change
    remove_column :decidim_volunteering_events, :capacity, :integer
  end
end
