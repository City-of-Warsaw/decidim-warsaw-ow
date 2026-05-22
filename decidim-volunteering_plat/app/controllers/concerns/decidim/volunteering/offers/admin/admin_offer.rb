# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module AdminOffer
          extend ActiveSupport::Concern

          included do
            add_breadcrumb_item_from_menu :admin_offer_menu

            helper_method :offer, :main_offer

            def offer
              @offer ||= params[:offer_id].present? ? Decidim::Volunteering::Offer.find(params[:offer_id]) : nil
            end

            # Returns the main offer (parent) if current offer is a revision,
            # otherwise returns the current offer. Use this for submenu links
            # that should always reference the main offer (not the revision).
            def main_offer
              return nil unless offer

              @main_offer ||= offer.parent_offer.presence || offer
            end
          end
        end
      end
    end
  end
end
