# This migration comes from decidim_volunteering_plat (originally 20250630102146)
class AddVerificationDateFieldToInstitution < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_institutions, :verification_date, :datetime, null: true, comment: "Date when the institution was verified by the administrator"
  end
end
