class RemoveExternalResourceUrlColumnFromDecidimVolunteeringEvents < ActiveRecord::Migration[7.0]
  def change
    remove_column :decidim_volunteering_events, :external_resource_url, :string
  end
end
