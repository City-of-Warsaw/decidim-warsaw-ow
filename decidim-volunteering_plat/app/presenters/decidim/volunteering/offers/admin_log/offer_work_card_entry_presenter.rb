# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module AdminLog
        class OfferWorkCardEntryPresenter < OfferResourceBasePresenter

          private

          def action_string
            case action
            when "create", "delete", "update"
              "decidim.volunteering.offers.admin_log.offer_work_card_entry.#{action}"
            else
              super
            end
          end
        end
      end
    end
  end
end
