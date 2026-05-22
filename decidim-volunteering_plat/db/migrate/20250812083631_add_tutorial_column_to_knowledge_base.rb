class AddTutorialColumnToKnowledgeBase < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_knowledge_base, :tutorial, :boolean, default: false
  end
end
