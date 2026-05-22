# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferSurveyQuestionnaire < Decidim::Form
          include TranslatableAttributes

          attribute :published_at, Decidim::Attributes::TimeWithZone
          attribute :questions, [Decidim::Forms::Admin::QuestionForm]

          def map_model(model)
            self.questions = model.questions.map do |question|
              Decidim::Forms::Admin::QuestionForm.from_model(question)
            end
          end
        end
      end
    end
  end
end
