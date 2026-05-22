class AddDeletedAtToDecidimKnowledgeBaseItem < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_knowledge_base, :deleted_at, :datetime, index: true
  end
end
