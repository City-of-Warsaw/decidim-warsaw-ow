# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module AdminLog
        class OfferEventPresenter < OfferResourceBasePresenter

          private

          def action_string
            case action
            when "create", "delete", "publish", "update", "finish"
              "decidim.volunteering.offers.admin_log.offer_event.#{action}"
            else
              super
            end
          end
        end
      end
    end
  end
end
