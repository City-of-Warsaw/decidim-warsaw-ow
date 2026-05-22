# This migration comes from decidim_volunteering_plat (originally 20260205142356)
class AddGivenConsentsColumnToDecidimVolunteeringInstitutionsInvitations < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_institutions_invitations, :given_consents, :jsonb, null: false, default: {}
  end
end
