# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class RegistrationConfirmationsController < ApplicationController

        helper_method :scope

        def show
          @offer_application = offer_application
          redirect_to offer_path(params[:offer_id]) unless offer_application
        end

        private

        def scope
          "decidim.volunteering.offers.registration_confirmation"
        end

        def offer_application
          @offer_application ||= Decidim::Volunteering::Offers::OfferApplication.find_by(offer: params[:offer_id], user: current_user)
        end
      end
    end
  end
end
