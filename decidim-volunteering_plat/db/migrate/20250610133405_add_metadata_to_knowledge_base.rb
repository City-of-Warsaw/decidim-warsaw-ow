class AddMetadataToKnowledgeBase < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_knowledge_base, :meta_title, :jsonb
    add_column :decidim_knowledge_base, :meta_description, :jsonb
  end
end
