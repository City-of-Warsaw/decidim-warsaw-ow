# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module AdminLog
        class OfferPresenter < Decidim::Log::BasePresenter

          private

          def action_string
            case action
            when "create", "approve", "archive", "clone", "delete", "expire", "suspend", "update"
              "decidim.volunteering.offers.admin_log.offer.#{action}"
            else
              super
            end
          end
        end
      end
    end
  end
end
