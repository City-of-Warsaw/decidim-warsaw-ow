module Decidim
  module Volunteering
    module Accounts
      class PositionsController < ApplicationController
        helper Decidim::Volunteering::Accounts::SidebarHelper

        def index
          enforce_permission_to(:enter, :positions, application:)
          @application ||= application
          @offer ||= application.offer
          @positions = Decidim::Volunteering::Offers::OfferApplicationPosition.where(decidim_volunteering_offer_application_id: @application.id).map(&:position)
        end

        private

        def application
          @application ||= Decidim::Volunteering::Offers::OfferApplication.find(params[:application_id])
        end
      end
    end
  end
end
