# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferWithdrawVerificationController < ApplicationController
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck

          helper Decidim::VolunteeringPlat::DataFormattingHelper

          before_action :check_permissions
          before_action :check_offer_modifiable, only: [:withdraw_verification]

          helper_method :offer

          def withdraw_verification
            @offer ||= Decidim::Volunteering::Offer.find(params[:id])
            Decidim::Volunteering::Offers::Admin::WithdrawVerificationOffer.call(@offer, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("success", scope: "decidim.admin.volunteering.offers.withdraw_verification")
                redirect_to edit_offer_path(@offer)
              end
              on(:invalid) do |error|
                flash[:alert] = I18n.t("error.#{error}", scope: "decidim.admin.volunteering.offers.withdraw_verification")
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
