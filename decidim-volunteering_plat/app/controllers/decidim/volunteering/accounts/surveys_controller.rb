# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      class SurveysController < ApplicationController
        helper Decidim::Volunteering::Accounts::SidebarHelper

        include Decidim::Forms::Concerns::HasQuestionnaire

        helper_method :allow_answers?, :application, :form_path, :questionnaire, :survey, :survey_type, :surveys, :update_url

        before_action :application

        def index
          enforce_permission_to(:enter, :surveys, application:)
        end

        def show
          enforce_permission_to(:enter, :survey, application:, survey:)
          return render template: "decidim/volunteering/accounts/surveys/answered_survey" if visitor_already_answered?

          @form = form(OfferSurveyQuestionnaire).from_model(questionnaire)
        end

        def update
          enforce_permission_to(:submit, :survey, application:, survey:)

          @form = form(OfferSurveyQuestionnaire).from_params(params[:questionnaire], session_token:, ip_hash:)
          Decidim::Forms::ResponseQuestionnaire.call(@form, questionnaire) do
            on(:ok) do
              send_notification_to_organizers
              redirect_to individual_survey_path(application, survey)
            end

            on(:invalid) do
              flash.now[:alert] = t("update.success", scope: "decidim.volunteering.offers.user_applications.surveys")
              render :show
            end
          end
        end

        private

        def allow_answers?
          questionnaire.published?
        end

        def application
          @application ||= Decidim::Volunteering::Offers::OfferApplication.find(params[:application_id])
        end

        def form_path
          decidim_volunteering_accounts.individual_survey_path
        end

        def questionnaire
          survey.questionnaire
        end

        def survey
          @survey ||= Decidim::Volunteering::Offers::OfferSurvey.find(params[:id])
        end

        def survey_type
          survey.metadata["survey_type"]
        end

        def surveys
          @surveys ||= Decidim::Volunteering::Accounts::AvailableUserSurveysQuery.for(application)
        end

        def update_url
          decidim_volunteering_accounts.individual_survey_path
        end

        def visitor_already_answered?
          questionnaire.responded_by?(current_user)
        end

        def send_notification_to_organizers
          offer = survey.offer

          # Get all organizers for this offer's institution who want to receive survey response notifications
          organizers = Decidim::Volunteering::NotificationHelper.users_with_notification(
            offer.organization,
            :organizer,
            :email_oferta_ankieta_o,
            default_value: true
          ).joins(:additional_data).where(
            decidim_volunteering_user_additional_data: { volunteering_institution_id: offer.decidim_volunteering_institution_id }
          )

          organizers.find_each do |organizer|
            Decidim::Volunteering::Offers::Admin::VerificationOfferMailer
              .send_new_survey_response_to_organizer(organizer, survey)
              .deliver_later
          end
        end
      end
    end
  end
end
