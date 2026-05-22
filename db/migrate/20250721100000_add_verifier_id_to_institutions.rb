class AddVerifierIdToInstitutions < ActiveRecord::Migration[7.0]
  def change
    # Add a new column to store the ID of the verifier
    add_column :decidim_volunteering_institutions, :verifier_id, :integer, null: true, comment: "ID of the user who verified the institution"

    # Add an index to the new column for faster lookups
    add_index :decidim_volunteering_institutions, :verifier_id, name: 'index_institutions_on_verifier_id'

    # Add a foreign key constraint to ensure referential integrity
    add_foreign_key :decidim_volunteering_institutions, :decidim_users, column: :verifier_id, on_delete: :nullify
  end
end
