class AddGivenConsentsColumnToDecidimVolunteeringEventApplications < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_event_applications, :given_consents, :jsonb, null: false, default: {}
  end
end
