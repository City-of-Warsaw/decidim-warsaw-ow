# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module AdminLog
        class OfferApplicationPresenter < OfferResourceBasePresenter

          private

          def action_string
            case action
            when "create", "delete", "read"
              "decidim.volunteering.offers.admin_log.offer_application.#{action}"
            else
              super
            end
          end
        end
      end
    end
  end
end
