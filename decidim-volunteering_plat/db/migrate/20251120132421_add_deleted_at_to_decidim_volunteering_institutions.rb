# frozen_string_literal: true

class AddDeletedAtToDecidimVolunteeringInstitutions < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_institutions, :deleted_at, :datetime
    add_index :decidim_volunteering_institutions, :deleted_at
  end
end
