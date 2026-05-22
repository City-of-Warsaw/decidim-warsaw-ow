# frozen_string_literal: true

module Decidim
  module Forms
    module Extended
      module Question
        extend ActiveSupport::Concern
        included do

          has_one :question_extended,
                  class_name: "Decidim::Forms::Extended::QuestionExtended",
                  foreign_key: "decidim_forms_question_id",
                  dependent: :destroy

          delegate :min_characters, :min_characters=, to: :question_extended, allow_nil: true

          after_initialize :build_question_extended, if: :new_record?

          accepts_nested_attributes_for :question_extended
        end
      end
    end
  end
end
