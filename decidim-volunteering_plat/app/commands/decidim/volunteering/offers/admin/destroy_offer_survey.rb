# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class DestroyOfferSurvey < Decidim::Commands::DestroyResource
          def initialize(survey, current_user)
            @survey = survey
            @current_user = current_user
          end

          def call
            Decidim.traceability.perform_action!(:delete, @survey, @current_user, extra_log_attributes) do
              @survey.destroy!
            end
            broadcast(:ok, @survey)
          end

          def extra_log_attributes
            {
              offer: {
                id: @survey.offer.id,
                title: @survey.offer.title
              },
              resource: {
                title: @survey.questionnaire.title
              }
            }
          end
        end
      end
    end
  end
end
