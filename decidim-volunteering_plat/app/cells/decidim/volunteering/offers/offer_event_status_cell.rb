# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferEventStatusCell < StatusCell
        protected

        def content
          t("offer_events.statuses.#{status}", scope: "decidim.volunteering.offers.admin")
        end

        def status
          @status ||= model.list_status
        end

        def success?
          status == "in_progress"
        end

        def warning?
          status == "upcoming"
        end
      end
    end
  end
end
