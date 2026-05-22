class DisableNotNullOnKnowledgeBaseCategory < ActiveRecord::Migration[7.0]
  def change
    change_column_null :decidim_knowledge_base, :decidim_knowledge_base_category_id, true
  end
end
