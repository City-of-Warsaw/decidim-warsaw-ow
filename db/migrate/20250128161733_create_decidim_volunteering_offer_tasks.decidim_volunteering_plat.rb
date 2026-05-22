# This migration comes from decidim_volunteering_plat (originally 20241231122243)
class CreateDecidimVolunteeringOfferTasks < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_offer_tasks do |t|
      t.belongs_to :decidim_volunteering_offer, foreign_key: true, index: { name: "decidim_volunt_offer_tasks_on_volunt_offer_id" }
      t.jsonb :title

      t.timestamps
    end
  end
end
