# frozen_string_literal: true

module Decidim
  module Volunteering
    class ApplicationQuestionnaireForm < Decidim::Form
      include ActiveModel::Validations::Callbacks

      # as questionnaire uses "answers" for the database relationships is
      # important not to use the same word here to avoid querying all the entries, resulting in a high performance penalty
      attribute :responses, Array[Decidim::Forms::ResponseForm]

      before_validation :before_validation

      validate :session_token_in_context

      # Private: Create the responses from the questionnaire questions
      #
      # Returns nothing.
      def map_model(model)
        self.responses = model.questions.map do |question|
          Decidim::Forms::ResponseForm.from_model(Decidim::Forms::Response.new(question:))
        end
      end

      # Add other responses to the context so AnswerForm can validate conditional questions
      def before_validation
        context.responses = attributes[:responses]
      end

      def session_token_in_context
        return if context&.session_token

        errors.add(:base, I18n.t("activemodel.errors.models.questionnaire.request_invalid"))
      end
    end
  end
end
