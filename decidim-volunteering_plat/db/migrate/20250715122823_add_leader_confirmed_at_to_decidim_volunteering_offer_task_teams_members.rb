class AddLeaderConfirmedAtToDecidimVolunteeringOfferTaskTeamsMembers < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offer_task_teams_members, :leader_confirmed_at, :datetime
  end
end
