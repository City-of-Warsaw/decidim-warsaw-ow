# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class SurveyAnswersController < ApplicationController

          include Decidim::Forms::Admin::Concerns::HasQuestionnaireResponses

          helper_method :offer, :survey

          layout "decidim/admin/offers/offer"

          def index
            enforce_permission_to(:index, :offer_survey_answers, offer:)
            @query = paginate(collection)
            @participants = participants(@query)
          end

          def show
            enforce_permission_to(:show, :offer_survey_answers, offer:)

            @participant = participant(participants_query.participant(params[:session_token]))
          end

          def export_all_answers
            enforce_permission_to(:index, :offer_survey_answers, offer:)
            
            return redirect_back(fallback_location: index_offer_survey_path(offer, survey)) if survey.questionnaire.responses.empty?
            
            format = params[:format]&.downcase || 'csv'
            
            unless %w[csv xls pdf].include?(format)
              flash[:alert] = t("export.invalid_format", scope: "decidim.volunteering.offers.admin.offer_survey_answers")
              return redirect_back(fallback_location: index_offer_survey_path(offer, survey))
            end

            begin
              survey_title = Decidim::Volunteering::Offers::Admin::SurveyAnswersExportService.sanitize_filename(survey.questionnaire.title)
              service = Decidim::Volunteering::Offers::Admin::SurveyAnswersExportService.new(
                survey,
                format: format,
                filename_base: "#{survey_title}_all_responses"
              )

              send_data service.call,
                        filename: service.filename_with_extension,
                        type: service.content_type,
                        disposition: "attachment"
            rescue StandardError => e
              Rails.logger.error "Survey answers export error: #{e.message}"
              flash[:alert] = t("export.error", scope: "decidim.volunteering.offers.admin.offer_survey_answers")
              redirect_back(fallback_location: index_offer_survey_path(offer, survey))
            end
          end

          def export_single_answer
            enforce_permission_to(:show, :offer_survey_answers, offer:)
            
            session_token = params[:session_token]
            return redirect_back(fallback_location: index_offer_survey_path(offer, survey)) if session_token.blank?
            
            format = params[:format]&.downcase || 'csv'
            
            unless %w[csv xls pdf].include?(format)
              flash[:alert] = t("export.invalid_format", scope: "decidim.volunteering.offers.admin.offer_survey_answers")
              return redirect_back(fallback_location: show_offer_survey_path(offer, survey, session_token: session_token))
            end

            begin
              survey_title = Decidim::Volunteering::Offers::Admin::SingleSurveyAnswerExportService.sanitize_filename(survey.questionnaire.title)
              service = Decidim::Volunteering::Offers::Admin::SingleSurveyAnswerExportService.new(
                survey,
                session_token: session_token,
                format: format,
                filename_base: "#{survey_title}_response"
              )

              send_data service.call,
                        filename: service.filename_with_extension,
                        type: service.content_type,
                        disposition: "attachment"
            rescue StandardError => e
              Rails.logger.error "Single survey answer export error: #{e.message}"
              flash[:alert] = t("export.error", scope: "decidim.volunteering.offers.admin.offer_survey_answers")
              redirect_back(fallback_location: show_offer_survey_path(offer, survey, session_token: session_token))
            end
          end

          private

          def questionnaire_participants_url
            index_offer_survey_path(offer, survey)
          end

          def questionnaire_participant_responses_url(session_token)
            show_offer_survey_path(offer, survey, { session_token: })
          end

          def offer
            @offer ||= Decidim::Volunteering::Offer.find(params[:offer_id])
          end

          def questionnaire_for
            survey
          end

          def survey
            @survey ||= Decidim::Volunteering::Offers::OfferSurvey.find(params[:id])
          end

          def participant(answer)
            Decidim::Volunteering::Offers::Admin::QuestionnaireParticipantPresenter.new(participant: answer)
          end

          def current_idx
            participant_ids.index(params[:session_token])
          end
        end
      end
    end
  end
end
