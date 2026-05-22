# This migration comes from decidim_forms_extended (originally 20250203143821)
class AddShortAnswerFormatToQuestion < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_forms_questions, :short_answer_format, :string
  end
end
