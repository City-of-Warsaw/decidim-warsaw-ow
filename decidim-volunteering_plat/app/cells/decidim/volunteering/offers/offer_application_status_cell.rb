# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferApplicationStatusCell < StatusCell

        protected

        def content
          t(model.application_status, scope: "decidim.volunteering.offers.user_applications.statuses")
        end

        def error?
          model.rejected_application_status?
        end

        def success?
          model.accepted_application_status?
        end

        def warning?
          model.in_recruitment_application_status?
        end
      end
    end
  end
end
