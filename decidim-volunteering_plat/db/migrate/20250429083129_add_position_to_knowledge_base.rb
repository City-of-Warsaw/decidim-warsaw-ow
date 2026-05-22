class AddPositionToKnowledgeBase < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_knowledge_base, :position, :integer, default: 0
  end
end
