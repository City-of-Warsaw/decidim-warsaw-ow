# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class QuestionnaireForm < Decidim::Forms::QuestionnaireForm

        attribute :responses, Array[AnswerForm]

        def map_model(model)
          self.responses = model.questions.map do |question|
            Decidim::Volunteering::Events::AnswerForm.from_model(Decidim::Forms::Answer.new(question:))
          end
        end
      end
    end
  end
end
