# This migration comes from decidim_forms_extended (originally 20250302205208)
class CreateDecidimFormsQuestionsExtended < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_forms_questions_extended do |t|
      t.integer :min_characters

      t.belongs_to :decidim_forms_question,
                   class_name: "Decidim::Forms::Question",
                   foreign_key: "decidim_question_id",
                   index: { name: "index_decidim_forms_extended_questions_question_id" }

      t.timestamps
    end
  end
end
