class ChangeHoursToDecimalInWorkCardEntries < ActiveRecord::Migration[7.0]
  def change
    # Use scale: 4 to maintain minute-level precision
    # e.g., 37 minutes = 0.6167 hours (needs 4 decimal places)
    change_column :decidim_volunteering_work_card_entries, :hours, :decimal, precision: 8, scale: 4
  end
end
