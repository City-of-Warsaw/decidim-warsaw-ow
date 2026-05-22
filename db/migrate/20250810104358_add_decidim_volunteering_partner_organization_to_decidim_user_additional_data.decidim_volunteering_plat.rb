# This migration comes from decidim_volunteering_plat (originally 20250810103756)
class AddDecidimVolunteeringPartnerOrganizationToDecidimUserAdditionalData < ActiveRecord::Migration[7.0]
  def change
    add_reference :decidim_volunteering_user_additional_data,
                  :decidim_volunteering_partner_organization,
                  foreign_key: { to_table: :decidim_volunteering_partner_organizations },
                  index: { name: "index_decidim_partner_organization_id_on_user_additional_data"}
  end
end
