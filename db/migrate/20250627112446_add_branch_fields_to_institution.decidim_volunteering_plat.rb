# This migration comes from decidim_volunteering_plat (originally 20250627112446)
class AddBranchFieldsToInstitution < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_institutions, :is_branch, :boolean, default: false, null: false
    add_column :decidim_volunteering_institutions, :legal_form, :string, null: true, default: nil
    add_column :decidim_volunteering_institutions, :video, :string, null: true, default: nil
    add_column :decidim_volunteering_institutions, :social_media, :jsonb, default: {}, null: false
    add_column :decidim_volunteering_institutions, :contact_email, :string, null: true, default: nil
    add_column :decidim_volunteering_institutions, :contact_phone, :string, null: true, default: nil
    add_column :decidim_volunteering_institutions, :contact_additional_info, :string, null: true, default: nil
  end
end
