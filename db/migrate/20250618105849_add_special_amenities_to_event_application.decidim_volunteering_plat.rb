# This migration comes from decidim_volunteering_plat (originally 20250618105714)
class AddSpecialAmenitiesToEventApplication < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_event_applications, :amenities, :string
  end
end
