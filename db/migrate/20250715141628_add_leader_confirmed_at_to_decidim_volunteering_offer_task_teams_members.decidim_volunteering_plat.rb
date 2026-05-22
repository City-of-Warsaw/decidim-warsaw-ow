# This migration comes from decidim_volunteering_plat (originally 20250715122823)
class AddLeaderConfirmedAtToDecidimVolunteeringOfferTaskTeamsMembers < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offer_task_teams_members, :leader_confirmed_at, :datetime
  end
end
