class ChangeEventIdNullOnWorkCardEntries < ActiveRecord::Migration[7.0]
  def change
    change_column_null :decidim_volunteering_work_card_entries, :event_id, true
  end
end
