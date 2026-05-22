# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Concern to check if offer can be modified before executing modifying actions.
        # Include this in controllers that modify offer-related resources.
        #
        # Example:
        #   class MyController < ApplicationController
        #     include OfferModifiabilityCheck
        #     before_action :check_offer_modifiable, only: [:create, :update, :destroy]
        #   end
        module OfferModifiabilityCheck
          extend ActiveSupport::Concern

          private

          # Check if the current offer can be modified (not archived or deleted)
          def check_offer_modifiable
            current_offer = offer_for_modifiability_check
            return unless current_offer

            if current_offer.status_archived?
              flash[:alert] = I18n.t("decidim.admin.volunteering.offers.actions.edit.error.offer_archived")
              redirect_back(fallback_location: offer_fallback_path)
            elsif current_offer.status_deleted?
              flash[:alert] = I18n.t("decidim.admin.volunteering.offers.actions.edit.error.offer_deleted")
              redirect_back(fallback_location: offer_fallback_path)
            end
          end

          # Override in controller if offer is accessed differently
          def offer_for_modifiability_check
            respond_to?(:offer) ? offer : nil
          end

          # Override in controller for custom fallback path
          def offer_fallback_path
            current_offer = offer_for_modifiability_check
            current_offer ? decidim_admin_volunteering_offers.offer_path(current_offer) : decidim_admin_volunteering_offers.offers_path
          end
        end
      end
    end
  end
end
