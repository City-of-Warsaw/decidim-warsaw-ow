# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferExpireController < ApplicationController
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck

          helper Decidim::VolunteeringPlat::DataFormattingHelper

          before_action :check_permissions
          before_action :check_offer_modifiable, only: [:expire]

          helper_method :offer

          def expire
            @offer ||= Decidim::Volunteering::Offer.find(params[:id])
            Decidim::Volunteering::Offers::Admin::ExpireOffer.call(@offer, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("success", scope: "decidim.admin.volunteering.offers.expire")
                redirect_to offers_path
              end
              on(:invalid) do |error|
                flash[:alert] = I18n.t("error.#{error}", scope: "decidim.admin.volunteering.offers.expire")
                redirect_to offers_path
              end
            end
          end

          private

          def check_permissions
            enforce_permission_to(:manage, :volunteering_offers)
          end

          def offer
            @offer ||= Decidim::Volunteering::Offer.find(params[:offer_verification_id] || params[:id])
          end

        end
      end
    end
  end
end
