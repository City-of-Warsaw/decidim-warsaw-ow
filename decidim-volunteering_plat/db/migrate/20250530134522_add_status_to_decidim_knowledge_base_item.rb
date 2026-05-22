class AddStatusToDecidimKnowledgeBaseItem < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_knowledge_base, :status, :string, index: true, default: "active"
  end
end
