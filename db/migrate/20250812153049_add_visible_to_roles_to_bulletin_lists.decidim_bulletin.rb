# frozen_string_literal: true

# This migration comes from decidim_bulletin (originally 20250812000001)
class AddVisibleToRolesToBulletinLists < ActiveRecord::Migration[6.0]
  def change
    add_column :decidim_bulletin_lists, :visible_to_roles, :string, array: true, default: []
  end
end
