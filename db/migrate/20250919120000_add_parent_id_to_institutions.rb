# frozen_string_literal: true

class AddParentIdToInstitutions < ActiveRecord::Migration[6.1]
  def change
    add_column :decidim_volunteering_institutions, :parent_id, :integer
    add_index :decidim_volunteering_institutions, :parent_id
    add_foreign_key :decidim_volunteering_institutions, :decidim_volunteering_institutions, column: :parent_id
  end
end