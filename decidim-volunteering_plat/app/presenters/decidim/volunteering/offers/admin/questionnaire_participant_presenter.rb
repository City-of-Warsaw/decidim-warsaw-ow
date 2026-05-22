# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class QuestionnaireParticipantPresenter < Decidim::Forms::Admin::QuestionnaireParticipantPresenter

          def answers
            siblings.map { |answer| QuestionnaireAnswerPresenter.new(answer:) }
          end
        end
      end
    end
  end
end
