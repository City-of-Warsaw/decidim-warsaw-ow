module Decidim
  module Volunteering
    module Offers
      module Admin
        class FunctionalitiesController < ApplicationController
          include Decidim::Volunteering::Offers::Admin::AdminOffer
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck

          layout "decidim/admin/offers/offer"

          before_action :check_offer_modifiable, only: [:update]

          def index
            enforce_permission_to(:manage, :functionalities, offer:)
          end

          def update
            enforce_permission_to(:manage, :functionalities, offer:)
            offer.update(modules: params[:modules])
            flash[:notice] = I18n.t("success", scope: "decidim.admin.volunteering.offers.functionalities.update")
            redirect_to offer_functionalities_path(offer_id: offer.id)
          end
        end
      end
    end
  end
end
