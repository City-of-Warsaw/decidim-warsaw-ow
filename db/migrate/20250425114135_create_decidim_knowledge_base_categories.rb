class CreateDecidimKnowledgeBaseCategories < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_knowledge_base_categories do |t|
      t.jsonb :title
      t.string :general_category
      t.integer :decidim_knowledge_base_category_id, foreign_key: true, index: { name: "index_decidim_knowledge_base_categories_on_parent_id" }
      t.timestamps
    end
  end
end
