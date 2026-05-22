# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class RegistrationFormsController < Decidim::Volunteering::Offers::Admin::ApplicationController
          include Decidim::Forms::Admin::Concerns::HasQuestionnaire
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck

          helper Decidim::Forms::Extended::Admin::FormHelper

          before_action :check_manage_permissions
          before_action :check_offer_modifiable, only: [:edit, :update]

          def questionnaire_for
            offer
          end

          def update_url
            offer_registration_form_path(offer_id: offer.id)
          end

          def after_update_url
            edit_offer_registration_form_path(offer_id: offer.id)
          end

          def public_url
            # Decidim::EngineRouter.main_proxy(current_component).join_offer_registration_path(offer)
            ""
          end

          private

          def check_manage_permissions
            enforce_permission_to(:manage, :volunteering_offers, current_offer: offer)
          end

          def offer
            @offer ||= Decidim::Volunteering::Offer.where(organization: current_organization).find(params[:offer_id])
          end
        end
      end
    end
  end
end
