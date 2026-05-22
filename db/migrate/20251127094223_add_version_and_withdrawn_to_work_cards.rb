# frozen_string_literal: true

class AddVersionAndWithdrawnToWorkCards < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_work_cards, :version, :integer, default: 1, null: false
    add_column :decidim_volunteering_work_cards, :withdrawn, :boolean, default: false, null: false
    add_index :decidim_volunteering_work_cards, [:decidim_user_id, :decidim_volunteering_offer_id, :version], 
              name: "index_work_cards_on_user_offer_version"
  end
end
