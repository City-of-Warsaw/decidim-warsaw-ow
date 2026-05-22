# frozen_string_literal: true

class CreateDecidimVolunteeringOfferEventTaskTeams < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_event_task_teams do |t|
      t.references :decidim_volunteering_offer_event, 
                   foreign_key: true, 
                   null: false, 
                   index: { name: 'idx_offer_event_task_teams_on_event_id' }
      t.references :decidim_volunteering_offer_task_team, 
                   foreign_key: true, 
                   null: false, 
                   index: { name: 'idx_offer_event_task_teams_on_task_team_id' }
      t.timestamps

      # Prevent duplicate targeting
      t.index [:decidim_volunteering_offer_event_id, :decidim_volunteering_offer_task_team_id],
              unique: true,
              name: 'idx_offer_event_task_teams_unique'
    end
  end
end
