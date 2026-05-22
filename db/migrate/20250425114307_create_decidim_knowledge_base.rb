class CreateDecidimKnowledgeBase < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_knowledge_base do |t|
      t.jsonb :title
      t.jsonb :body
      t.string :slug
      t.string :viewers, array: true, default: []
      t.boolean :private, default: false
      t.references :decidim_organization, null: false, foreign_key: true, index: { name: "index_decidim_knowledge_base_on_decidim_organization" }
      t.references :decidim_user, null: false, foreign_key: true, index: true
      t.references :decidim_knowledge_base_category, null: false, foreign_key: true, index: { name: "index_decidim_knowledge_cat_on_decidim_knowledge_base" }
      t.timestamps
    end
  end
end
