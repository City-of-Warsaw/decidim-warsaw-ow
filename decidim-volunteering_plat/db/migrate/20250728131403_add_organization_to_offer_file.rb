class AddOrganizationToOfferFile < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offer_files, :decidim_organization_id, :integer, null: false, foreign_key: true, index: { name: "idx_offer_files_on_decidim_organization_id" }
  end
end
