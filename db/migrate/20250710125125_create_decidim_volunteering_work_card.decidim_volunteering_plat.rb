class CreateDecidimVolunteeringWorkCard < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_work_cards do |t|
      t.references :decidim_user, null: false, foreign_key: { to_table: :decidim_users }, index: { name: "index_decidim_volunteering_work_cards_on_decidim_user" }
      t.references :decidim_volunteering_offer, null: false, foreign_key: { to_table: :decidim_volunteering_offers }, index: { name: "index_decidim_work_cards_on_decidim_offer" }
      t.timestamps
    end

    create_table :decidim_volunteering_work_card_entries do |t|
      t.references :work_card, null: false, foreign_key: { to_table: :decidim_volunteering_work_cards }, index: { name: "index_decidim_volunteering_work_card_entries_on_work_card" }
      t.references :event, null: true, foreign_key: { to_table: :decidim_volunteering_events }, index: { name: "index_decidim_volunteering_work_card_entries_on_event" }
      t.string :event_name, null: false
      t.datetime :start_date, null: false
      t.datetime :end_date, null: false
      t.integer :hours, null: false
      t.string :status, null: false, default: 'draft'
      t.string :addition_method, null: false, default: 'automatic'
      t.timestamps
    end
  end
end
