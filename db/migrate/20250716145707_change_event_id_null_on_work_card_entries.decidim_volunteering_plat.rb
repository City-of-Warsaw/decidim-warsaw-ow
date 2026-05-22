# This migration comes from decidim_volunteering_plat (originally 20250716145619)
class ChangeEventIdNullOnWorkCardEntries < ActiveRecord::Migration[7.0]
  def change
    change_column_null :decidim_volunteering_work_card_entries, :event_id, true
  end
end
