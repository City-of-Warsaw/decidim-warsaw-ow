# frozen_string_literal: true

module Decidim
  module Forms
    module Extended
      module Admin
        # Decidim 0.31 keeps questionnaire questions on a separate questions form.
        # Offer and event admin still submit metadata and questions together,
        # so the questions collection stays available on QuestionnaireForm.
        module QuestionnaireForm
          extend ActiveSupport::Concern

          prepended do
            unless attribute_names.include?("questions")
              attribute :questions, Array[Decidim::Forms::Admin::QuestionForm]
            end
          end

          def map_model(model)
            super
            return unless model.respond_to?(:questions)

            self.questions = model.questions.map do |question|
              Decidim::Forms::Admin::QuestionForm.from_model(question)
            end
          end
        end
      end
    end
  end
end
