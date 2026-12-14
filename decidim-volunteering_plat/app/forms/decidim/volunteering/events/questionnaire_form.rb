# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class QuestionnaireForm < Decidim::Forms::QuestionnaireForm

        attribute :responses, Array[ResponseForm]

        def map_model(model)
          self.responses = model.questions.map do |question|
            Decidim::Volunteering::Events::ResponseForm.from_model(Decidim::Forms::Response.new(question:))
          end
        end
      end
    end
  end
end
