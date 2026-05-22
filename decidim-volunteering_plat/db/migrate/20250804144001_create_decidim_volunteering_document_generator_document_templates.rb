class CreateDecidimVolunteeringDocumentGeneratorDocumentTemplates < ActiveRecord::Migration[6.1]
  def up
    create_table :decidim_volunteering_document_generator_templates do |t|
      t.references :decidim_organization, null: false, foreign_key: { to_table: :decidim_organizations }, index: { name: "idx_doc_templates_on_organization" }
      t.references :decidim_author, null: false, foreign_key: { to_table: :decidim_users }, index: { name: "idx_doc_templates_on_author" }
      t.references :decidim_volunteering_offer, null: true, foreign_key: { to_table: :decidim_volunteering_offers }, index: { name: "idx_doc_templates_on_offer" }
      
      t.jsonb :name, null: false
      t.jsonb :content, null: false
      t.string :template_type, null: false, default: "institution"
      t.jsonb :available_placeholders, null: true, default: []
      t.datetime :deleted_at, null: true
      t.text :description, null: true
      t.integer :template_version, null: false, default: 1
      t.string :template_hash, null: false

      t.timestamps
    end

    add_index :decidim_volunteering_document_generator_templates, 
              [:decidim_organization_id, :template_type], 
              name: "idx_doc_templates_on_org_and_type"
    add_index :decidim_volunteering_document_generator_templates,
              :deleted_at,
              name: "idx_doc_templates_on_deleted"
    add_index :decidim_volunteering_document_generator_templates,
              [:decidim_organization_id, :template_version],
              name: "idx_doc_templates_on_org_and_version"
    add_index :decidim_volunteering_document_generator_templates,
              [:template_hash, :template_version],
              name: "idx_doc_templates_on_hash_and_version"
    add_index :decidim_volunteering_document_generator_templates,
              :template_hash,
              name: "idx_doc_templates_on_template_hash"
  end

  def down
    drop_table :decidim_volunteering_document_generator_templates
  end
end
