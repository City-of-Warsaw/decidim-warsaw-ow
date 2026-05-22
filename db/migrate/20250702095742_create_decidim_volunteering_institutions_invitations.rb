class CreateDecidimVolunteeringInstitutionsInvitations < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_institutions_invitations do |t|
      t.references :institution, null: false, foreign_key: { to_table: :decidim_volunteering_institutions }, index: { name: 'index_invitations_on_institution_id' }
      t.references :invited_by, null: false, foreign_key: { to_table: :decidim_users }, index: { name: 'index_invitations_on_invited_by_id' }
      t.string :email, null: false
      t.string :invitation_token, null: false
      t.datetime :expires_at, null: false
      t.datetime :accepted_at
      t.references :accepted_by, null: true, foreign_key: { to_table: :decidim_users }, index: { name: 'index_invitations_on_accepted_by_id' }

      t.timestamps
    end

    add_index :decidim_volunteering_institutions_invitations, :invitation_token, unique: true, name: 'index_invitations_on_token'
    add_index :decidim_volunteering_institutions_invitations, :email, name: 'index_invitations_on_email'
    add_index :decidim_volunteering_institutions_invitations, [:institution_id, :email], name: 'index_invitations_on_institution_and_email'
  end
end
