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
          return :in_progress if success?

          return :upcoming if warning?

          :finished
        end

        def success?
          model.registration_started? && !model.finished?
        end

        def warning?
          !model.registration_started?
        end
      end
    end
  end
end
