# This migration comes from decidim_volunteering_plat (originally 20250707080556)
class CreateDecidimVolunteeringOfferTaskTeamsMembers < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_task_teams_members do |t|

      t.belongs_to :decidim_volunteering_offer_task_team,
                   class: "Decidim::Volunteering::Offers::OfferTaskTeam",
                   foreign_key: true,
                   null: false,
                   index: { name: "decidim_volunteering_offer_task_teams_members_on_task_team_id" }

      t.belongs_to :decidim_user,
                   class: "Decidim::User",
                   foreign_key: true,
                   null: false,
                   index: { name: "decidim_volunteering_offer_task_teams_members_on_user_id" }

      t.boolean :leader, default: false, null: false

      t.timestamps
    end

    add_index :decidim_volunteering_offer_task_teams_members,
              :decidim_volunteering_offer_task_team_id,
              unique: true,
              where: "leader = true",
              name: "index_unique_leader_per_volunteering_task_team"
  end
end
