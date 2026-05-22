# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class PublishOfferSurvey < Decidim::Command

          def initialize(survey, user)
            @survey = survey
            @offer = survey.offer
            @user = user
          end

          def call
            return broadcast(:invalid) if @survey.finished? || @survey.questionnaire.published_at.present?

            Decidim.traceability.perform_action!(:publish, @survey, @user, extra_log_attributes) do
              publish_survey!
            end
            notify_users
            broadcast(:ok, @survey)
          end

          private

          def publish_survey!
            @survey.questionnaire.published_at = Time.zone.now
            @survey.questionnaire.save!
          end

          def notify_users
            # IMPORTANT: Use offer as resource (not survey) to avoid cascade deletion
            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.offers.new_offer_survey",
              event_class: Decidim::Volunteering::Offers::Admin::Offers::NewOfferSurveyEvent,
              resource: @offer,
              affected_users: users,
              extra: {
                survey_id: @survey.id,
                survey_title: @survey.questionnaire.title,
                offer_title: @offer.title
              },
              force_send: true
            )
          end

          def users
            Decidim::Volunteering::Offers::Admin::OfferSurveyRecipientsQuery.for(@survey)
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
