# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class SurveysController < ApplicationController
          include Decidim::Paginable
          include Decidim::Forms::Admin::Concerns::HasQuestionnaire
          include Decidim::Volunteering::Offers::Admin::SurveysFilterable
          include Decidim::Volunteering::Offers::Admin::AdminOffer
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck

          helper Decidim::VolunteeringPlat::TagsHelper
          helper Decidim::Forms::Admin::ApplicationHelper
          helper Decidim::Forms::Extended::Admin::FormHelper

          helper_method :offer, :offers_select_options, :answer_options_url, :questionnaire, :survey, :surveys

          before_action :set_breadcrumbs
          before_action :check_offer_modifiable, only: [:new, :create, :edit, :update, :destroy, :finish, :publish]

          QUESTION_TYPES = %w(short_response long_response single_option multiple_option files).freeze

          layout "decidim/admin/offers/offer"
          def index
            enforce_permission_to(:manage, :offer_surveys, offer:)
            @form = form(Decidim::Volunteering::Offers::Admin::OfferSurveyCloningForm).from_params(offer_id: params[:offer_id])
          end

          def show
            enforce_permission_to(:manage, :offer_survey, survey:)
          end

          def new
            enforce_permission_to(:create, :offer_survey, offer:)
            @form = form(Decidim::Volunteering::Offers::Admin::OfferSurveyForm).from_params({}, offer:)
            @form.questionnaire = form(OfferSurveyQuestionnaire).instance
          end

          def create
            enforce_permission_to(:create, :offer_survey, offer:)
            @form = form(Decidim::Volunteering::Offers::Admin::OfferSurveyForm).from_params(params, offer:)

            Decidim::Volunteering::Offers::Admin::CreateOfferSurvey.call(@form, offer) do
              on(:ok) do
                flash[:notice] = t("create.success", scope: "decidim.volunteering.offers.admin.offer_surveys")
                redirect_to decidim_admin_volunteering_offers.offer_surveys_path(offer)
              end

              on(:invalid) do
                flash.now[:alert] = t("create.error", scope: "decidim.volunteering.offers.admin.offer_surveys")
                render :new
              end
            end
          end

          def edit
            enforce_permission_to(:update, :offer_survey, survey:, offer:)
            @form = form(Decidim::Volunteering::Offers::Admin::OfferSurveyForm).from_model(survey)
          end

          def update
            enforce_permission_to(:update, :offer_survey, survey:, offer:)
            @form = form(Decidim::Volunteering::Offers::Admin::OfferSurveyForm).from_params(params, offer:)

            Decidim::Volunteering::Offers::Admin::UpdateOfferSurvey.call(@form, offer, survey) do
              on(:ok) do
                flash[:notice] = t("update.success", scope: "decidim.volunteering.offers.admin.offer_surveys")
                redirect_to decidim_admin_volunteering_offers.offer_surveys_path(offer)
              end

              on(:invalid) do
                flash.now[:alert] = t("update.error", scope: "decidim.volunteering.offers.admin.offer_surveys")
                render :edit
              end
            end
          end

          def destroy
            enforce_permission_to(:manage, :offer_surveys, offer:)

            Decidim::Volunteering::Offers::Admin::DestroyOfferSurvey.call(survey, current_user) do
              on(:ok) do
                flash[:notice] = t("destroy.success", scope: "decidim.volunteering.offers.admin.offer_surveys")
              end

              on(:invalid) do
                flash.now[:alert] = t("destroy.error", scope: "decidim.volunteering.offers.admin.offer_surveys")
              end
              redirect_to decidim_admin_volunteering_offers.offer_surveys_path(offer)
            end
          end

          def finish
            enforce_permission_to(:manage, :offer_surveys, offer:)

            Decidim::Volunteering::Offers::Admin::FinishOfferSurvey.call(survey, current_user) do
              on(:ok) do
                flash[:notice] = t("finish.success", scope: "decidim.volunteering.offers.admin.offer_surveys")
              end

              on(:invalid) do
                flash.now[:alert] = t("finish.error", scope: "decidim.volunteering.offers.admin.offer_surveys")
              end
              redirect_to decidim_admin_volunteering_offers.offer_surveys_path(offer)
            end
          end

          def publish
            enforce_permission_to(:manage, :offer_surveys, offer:)

            Decidim::Volunteering::Offers::Admin::PublishOfferSurvey.call(survey, current_user) do
              on(:ok) do
                flash[:notice] = t("publish.success", scope: "decidim.volunteering.offers.admin.offer_surveys")
              end

              on(:invalid) do
                flash.now[:alert] = t("publish.error", scope: "decidim.volunteering.offers.admin.offer_surveys")
              end
              redirect_to decidim_admin_volunteering_offers.offer_surveys_path(offer)
            end
          end

          def export_answers
            enforce_permission_to(:manage, :offer_surveys, offer:)

            return redirect_back(fallback_location: decidim_admin_volunteering_offers.offer_surveys_path(offer)) if survey.questionnaire.responses.empty?

            format = params[:format]&.downcase || 'csv'

            unless %w[csv xls pdf].include?(format)
              flash[:alert] = t("export.invalid_format", scope: "decidim.volunteering.offers.admin.offer_surveys")
              return redirect_back(fallback_location: decidim_admin_volunteering_offers.offer_surveys_path(offer))
            end

            begin
              survey_title = Decidim::Volunteering::Offers::Admin::SurveyAnswersExportService.sanitize_filename(survey.questionnaire.title)
              service = Decidim::Volunteering::Offers::Admin::SurveyAnswersExportService.new(
                survey,
                format: format,
                filename_base: "#{survey_title}_results"
              )

              send_data service.call,
                        filename: service.filename_with_extension,
                        type: service.content_type,
                        disposition: "attachment"
            rescue StandardError => e
              Rails.logger.error "Survey answers export error: #{e.message}"
              flash[:alert] = t("export.error", scope: "decidim.volunteering.offers.admin.offer_surveys")
              redirect_back(fallback_location: decidim_admin_volunteering_offers.offer_surveys_path(offer))
            end
          end

          def questionnaire_for
            survey
          end

          def response_options_url(params)
            nil
          end

          private

          def collection
            @collection ||= Decidim::Volunteering::Offers::OfferSurvey.where(offer: params[:offer_id])
                                                                      .joins(:questionnaire)
          end

          def question_types
            @question_types ||= QUESTION_TYPES.map do |question_type|
              [question_type, I18n.t("decidim.forms.question_types.#{question_type}")]
            end
          end

          def questionnaire
            @questionnaire ||= Decidim::Forms::Questionnaire.find_or_initialize_by(questionnaire_for:)
          end

          def offers
            @offers ||= Decidim::Volunteering::Offer.where(institution: offer.institution)
                                                    .where(status: [:active, :expired])
          end

          def offers_select_options
            @offers_select_options = offers
                                         .sort_by { |item| item.id == params[:offer_id].to_i ? 0 : 1 }
                                         .map do |item|
              label = if item.id == params[:offer_id].to_i
                        t("decidim.volunteering.offers.admin.offer_survey_cloning.clone_within_current_offer")
                      else
                        t("decidim.volunteering.offers.admin.offer_survey_cloning.clone_and_move_to_offer_x", title: translated_attribute(item.title))
                      end
              [label, item.id]
            end
            @offers_select_options
          end

          def survey
            if params[:id].present?
              @survey ||= Decidim::Volunteering::Offers::OfferSurvey.find(params[:id])
            else
              @survey ||= Decidim::Volunteering::Offers::OfferSurvey.new(offer:)
            end
          end

          def surveys
            @surveys ||= filtered_collection
          end

          def set_breadcrumbs
            return unless params[:id].present?

            controller_breadcrumb_items << {
              label: translated_attribute(survey.questionnaire.title),
              active: true
            }
          end
        end
      end
    end
  end
end
