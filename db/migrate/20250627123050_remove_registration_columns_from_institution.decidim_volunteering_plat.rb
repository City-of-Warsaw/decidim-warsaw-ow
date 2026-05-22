# This migration comes from decidim_volunteering_plat (originally 20250627112446)
class RemoveRegistrationColumnsFromInstitution < ActiveRecord::Migration[7.0]
  def change
    remove_column :decidim_volunteering_institutions, :registration_number, :string
    remove_column :decidim_volunteering_institutions, :registration_authority, :string
  end
end
