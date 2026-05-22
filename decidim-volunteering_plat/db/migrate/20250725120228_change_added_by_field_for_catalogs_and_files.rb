class ChangeAddedByFieldForCatalogsAndFiles < ActiveRecord::Migration[7.0]
  def change
    rename_column :decidim_volunteering_offer_catalogs, :added_by, :decidim_user_id
    add_foreign_key :decidim_volunteering_offer_catalogs, :decidim_users, column: :decidim_user_id
    rename_column :decidim_volunteering_offer_files, :added_by_id, :decidim_user_id
  end
end
