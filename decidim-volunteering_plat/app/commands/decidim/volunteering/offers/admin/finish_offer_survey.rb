# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class FinishOfferSurvey < Decidim::Command

          def initialize(survey, user)
            @survey = survey
            @offer = survey.offer
            @user = user
          end

          def call
            return broadcast(:invalid) if @survey.finished?

            Decidim.traceability.perform_action!(:finish, @survey, @user, extra_log_attributes) do
              finish_survey!
            end
            broadcast(:ok, @survey)
          end

          private

          def finish_survey!
            @survey.finished_at = Time.zone.now
            @survey.save!
          end

          def extra_log_attributes
            {
              offer: {
                id: @offer.id,
                title: @offer.title
              }
            }
          end
        end
      end
    end
  end
end
