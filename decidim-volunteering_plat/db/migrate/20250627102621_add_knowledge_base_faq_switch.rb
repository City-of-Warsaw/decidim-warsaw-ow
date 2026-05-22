class AddKnowledgeBaseFaqSwitch < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_knowledge_base, :faq, :string, default: nil
    add_check_constraint :decidim_knowledge_base, "faq IN ('faq_v', 'faq_o') OR faq IS NULL", name: "check_faq_values"
  end
end
