# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class SurveyCopiesController < ApplicationController
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck

          helper_method :offer, :offers, :survey

          before_action :check_offer_modifiable, only: [:create]

          def create
            enforce_permission_to(:create, :offer_survey, offer:)
            @form = form(Decidim::Volunteering::Offers::Admin::OfferSurveyCloningForm).from_params(params)
            Decidim::Volunteering::Offers::Admin::DuplicateOfferSurvey.call(@form, survey) do
              on(:ok) do |cloned_survey|
                flash[:notice] = t("create.success", scope: "decidim.volunteering.offers.admin.offer_survey_cloning")
                redirect_to edit_offer_survey_path(params[:offer_id], cloned_survey)
              end

              on(:invalid) do
                flash[:alert] = t("create.error", scope: "decidim.volunteering.offers.admin.offer_survey_cloning")
                redirect_back(fallback_location: offer_surveys_path(@offer))
              end
            end
          end

          private

          def offer
            @offer ||= Decidim::Volunteering::Offer.find(params[:offer_id])
          end

          def offers
            @offers ||= Decidim::Volunteering::Offer.where(institution: offer.institution)
                                                    .where(status: [:active, :archived])
                                                    .sort_by { |item| item.id === offer.id ? 0 : 1 }
          end

          def survey
            @survey ||= Decidim::Volunteering::Offers::OfferSurvey.find(params[:survey_id])
          end
        end
      end
    end
  end
end
