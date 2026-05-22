class AddVisibilityDatesToDecidimKnowledgeBase < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_knowledge_base, :visibility_start_date, :datetime
    add_column :decidim_knowledge_base, :visibility_end_date, :datetime
  end
end
