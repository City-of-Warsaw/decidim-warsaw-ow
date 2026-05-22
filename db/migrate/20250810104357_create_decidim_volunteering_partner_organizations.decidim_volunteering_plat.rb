# This migration comes from decidim_volunteering_plat (originally 20250810103412)
class CreateDecidimVolunteeringPartnerOrganizations < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_partner_organizations do |t|
      t.string :name, null: false
      t.datetime :deleted_at
      t.belongs_to :decidim_organization, class_name: "Decidim::Organization", null: false, foreign_key: true,
                   index: { name: "index_decidim_volunteering_partner_org_on_decidim_organization"}

      t.timestamps
    end
  end
end
