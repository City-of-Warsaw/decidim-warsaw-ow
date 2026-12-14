# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class QuestionnaireParticipantPresenter < Decidim::Forms::Admin::QuestionnaireParticipantPresenter

          def answers
            siblings.map { |response| QuestionnaireAnswerPresenter.new(response:) }
          end
        end
      end
    end
  end
end
