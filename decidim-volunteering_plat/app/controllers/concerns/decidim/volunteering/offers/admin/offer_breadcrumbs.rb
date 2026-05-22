# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module OfferBreadcrumbs
          extend ActiveSupport::Concern
          included do
            helper_method :context_breadcrumb_items

            add_breadcrumb_item_from_menu :admin_offers_menu
          end

          private

          def current_offer_path
            decidim_admin_volunteering_offers.details_offer_path(offer)
          end

          def context_breadcrumb_items
            @context_breadcrumb_items ||= [current_offer_breadcrumb_item].flatten.compact_blank
          end

          def current_offer_breadcrumb_item
            return {} if offer_id.blank?

            {
              label: translated_attribute(offer.title),
              url: current_offer_path,
              active: true,
              resource: offer
            }
          end

          def offer
            @offer ||= Decidim::Volunteering::Offer.find(offer_id)
          end

          def offer_id
            params[:offer_id] || params[:id]
          end
        end
      end
    end
  end
end
