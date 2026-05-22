# frozen_string_literal: true

module Decidim
  module Forms
    module Extended
      class QuestionExtended < ApplicationRecord
        self.table_name = "decidim_forms_questions_extended"

        belongs_to :question, class_name: "Decidim::Forms::Question", foreign_key: "decidim_forms_question_id", optional: true
      end
    end
  end
end
