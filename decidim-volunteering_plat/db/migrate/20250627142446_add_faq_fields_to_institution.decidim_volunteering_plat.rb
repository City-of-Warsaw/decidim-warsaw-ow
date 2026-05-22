# This migration comes from decidim_volunteering_plat (originally 20250627112446)
class AddFaqFieldsToInstitution < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_institutions, :faq_about_us, :string
    add_column :decidim_volunteering_institutions, :faq_mission_values, :string
    add_column :decidim_volunteering_institutions, :faq_volunteers_role, :string
    add_column :decidim_volunteering_institutions, :faq_what_makes_us_unique, :string
    add_column :decidim_volunteering_institutions, :faq_volunteers_support, :string
  end
end
