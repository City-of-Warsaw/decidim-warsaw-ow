# frozen_string_literal: true

class AddVisibleToRolesToBulletinLists < ActiveRecord::Migration[6.0]
  def change
    add_column :decidim_bulletin_lists, :visible_to_roles, :string, array: true, default: []
  end
end
