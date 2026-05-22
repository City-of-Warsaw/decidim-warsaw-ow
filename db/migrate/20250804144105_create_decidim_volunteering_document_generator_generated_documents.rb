class CreateDecidimVolunteeringDocumentGeneratorGeneratedDocuments < ActiveRecord::Migration[6.1]
  def up
    create_table :decidim_volunteering_document_generator_documents do |t|
      t.references :decidim_organization, null: false, foreign_key: { to_table: :decidim_organizations }, index: { name: "idx_gen_docs_on_organization" }
      t.references :decidim_document_template, null: false, foreign_key: { to_table: :decidim_volunteering_document_generator_templates }, index: { name: "idx_gen_docs_on_template" }
      t.references :decidim_generated_by, null: false, foreign_key: { to_table: :decidim_users }, index: { name: "idx_gen_docs_on_generated_by" }
      t.references :decidim_volunteering_offer, null: true, foreign_key: { to_table: :decidim_volunteering_offers }, index: { name: "idx_gen_docs_on_offer" }
      t.references :decidim_volunteering_application, null: true, foreign_key: { to_table: :decidim_volunteering_offer_applications }, index: { name: "idx_gen_docs_on_application" }
      
      t.jsonb :custom_name, null: true
      t.datetime :generated_at, null: true
      t.datetime :valid_until, null: true
      t.jsonb :data_snapshot, null: true
      t.boolean :visible_to_volunteers, null: false, default: false
      t.string :document_type, null: true
      t.integer :downloads_count, null: false, default: 0
      t.datetime :last_downloaded_at, null: true
      t.datetime :deleted_at, null: true
      
      t.timestamps
    end

    add_index :decidim_volunteering_document_generator_documents, 
              :generated_at, 
              name: "idx_gen_docs_on_generated_at"
    add_index :decidim_volunteering_document_generator_documents, 
              :valid_until, 
              name: "idx_gen_docs_on_valid_until"
    add_index :decidim_volunteering_document_generator_documents,
              :visible_to_volunteers,
              name: "idx_gen_docs_on_visibility"
    add_index :decidim_volunteering_document_generator_documents,
              :downloads_count,
              name: "idx_gen_docs_on_downloads"
    add_index :decidim_volunteering_document_generator_documents,
              :deleted_at,
              name: "idx_gen_docs_on_deleted"
  end

  def down
    drop_table :decidim_volunteering_document_generator_documents
  end
end
