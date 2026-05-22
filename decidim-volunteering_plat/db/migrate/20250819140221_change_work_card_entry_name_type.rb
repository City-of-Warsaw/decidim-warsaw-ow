class ChangeWorkCardEntryNameType < ActiveRecord::Migration[7.0]
  def change
    change_column :decidim_volunteering_work_card_entries, :event_name, :jsonb, using: 'event_name::jsonb'
  end
end
