# frozen_string_literal: true

# This migration comes from decidim_bulletin (originally 20250815000001)
class AddOrganizationToDecidimBulletinTables < ActiveRecord::Migration[7.0]
  def change
    # Add organization reference to lists
    add_reference :decidim_bulletin_lists, :decidim_organization, foreign_key: { to_table: :decidim_organizations },
                                                                  index: { name: "idx_bulletin_lists_on_decidim_organization_id" }

    # Add organization reference to campaigns
    add_reference :decidim_bulletin_campaigns, :decidim_organization, foreign_key: { to_table: :decidim_organizations },
                                                                      index: { name: "idx_bulletin_campaigns_on_decidim_organization_id" }

    # Add organization reference to email_templates
    add_reference :decidim_bulletin_email_templates, :decidim_organization, foreign_key: { to_table: :decidim_organizations },
                                                                            index: { name: "idx_bulletin_email_templates_on_decidim_organization_id" }

    # Add organization reference to email_servers
    add_reference :decidim_bulletin_email_servers, :decidim_organization, foreign_key: { to_table: :decidim_organizations },
                                                                          index: { name: "idx_bulletin_email_servers_on_decidim_organization_id" }
  end
end
