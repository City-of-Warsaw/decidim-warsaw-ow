# This migration comes from decidim_volunteering_plat (originally 20250704151729)
class CreateDecidimVolunteeringOfferTaskTeams < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_task_teams do |t|
      t.string :name, null: false
      t.belongs_to :decidim_volunteering_offer,
                   class_name: "Decidim::Volunteering::Offer",
                   foreign_key: true,
                   index: { name: "index_decidim_volunteering_offer_task_teams_on_offer_id" }

      t.timestamps
    end

    add_index :decidim_volunteering_offer_task_teams,
              [:name, :decidim_volunteering_offer_id],
              unique: true,
              name: "index_unique_offer_task_team_name_within_offer"
  end
end
