class AddPositionToKnowledgeBaseCategories < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_knowledge_base_categories, :position, :integer, default: 0
  end
end
