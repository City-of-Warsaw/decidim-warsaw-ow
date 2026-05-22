module Decidim
  module Volunteering
    module Offers
      module Admin
        class ApplicationSendMessageController < ApplicationController
          include Decidim::Volunteering::Offers::Admin::AdminOffer
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck

          before_action :check_offer_modifiable, only: [:update]

          def update
            @application = Decidim::Volunteering::Offers::OfferApplication.find(params[:individual_application_id])
            
            # Check if user has permission to manage this offer
            enforce_permission_to(:enter, :offer, offer: @application.offer)
            
            # @application = Decidim::Volunteering::Offers::OfferApplication.where(decidim_volunteering_offer_id: @offer.id)
            MessageUser.call(@application, @application.user) do
              on(:ok) do
                flash[:notice] = I18n.t("events.update.success", scope: "decidim.admin")
                redirect_to offer_individual_applications_path(params[:offer_id])
              end
              on(:invalid) do
                flash[:alert] = I18n.t("events.update.error", scope: "decidim.admin")
                redirect_to offer_individual_applications_path(params[:offer_id])
              end
            end
          end
        end
      end
    end
  end
end
