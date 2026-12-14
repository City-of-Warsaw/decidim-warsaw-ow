# This migration comes from decidim_volunteering_plat (originally 20261201120000)
# frozen_string_literal: true

class AddHighlightPositionToDecidimVolunteeringNews < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_news, :highlight_position, :integer

    add_index :decidim_volunteering_news,
              [:decidim_organization_id, :highlight_position],
              unique: true,
              where: "highlight_position IS NOT NULL",
              name: "idx_volunteering_news_unique_highlight_position"

    add_check_constraint :decidim_volunteering_news,
                         "highlight_position IS NULL OR highlight_position IN (1, 2, 3)",
                         name: "decidim_volunteering_news_highlight_position_range"
  end
end
