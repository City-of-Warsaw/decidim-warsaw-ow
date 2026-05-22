class ModifyEventForeignKeyInWorkCardEntries < ActiveRecord::Migration[7.0]
  def change
    remove_foreign_key :decidim_volunteering_work_card_entries, :decidim_volunteering_events
    rename_column :decidim_volunteering_work_card_entries, :event_id, :decidim_volunteering_offer_event_id
    add_foreign_key :decidim_volunteering_work_card_entries, :decidim_volunteering_offer_events, column: :decidim_volunteering_offer_event_id
  end
end
