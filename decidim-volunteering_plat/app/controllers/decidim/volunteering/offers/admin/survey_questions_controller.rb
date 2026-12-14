# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class SurveyQuestionsController < ApplicationController
          include Decidim::Volunteering::Offers::Admin::AdminOffer

          helper_method :offer, :questionnaire, :survey

          before_action :set_breadcrumbs

          layout "decidim/admin/offers/offer"

          def show
            enforce_permission_to(:enter, :offer_survey_preview, offer:)
          end

          def offer
            @offer ||= Decidim::Volunteering::Offer.find(params[:offer_id])
          end

          def survey
            @survey ||= Decidim::Volunteering::Offers::OfferSurvey
                          .includes({ questionnaire: [{ questions: [:question_extended, :response_options] }] }, :positions, :task_teams)
                          .find(params[:id])
          end

          def questionnaire
            @questionnaire ||= survey.questionnaire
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
