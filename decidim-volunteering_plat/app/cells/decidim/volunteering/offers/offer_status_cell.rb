# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferStatusCell < StatusCell

        protected

        def content
          t(status, scope: "decidim.volunteering.offers.offer_status")
        end

        def icon_name

          return :ongoing if [Enums::OfferStatus::ACTIVE, Enums::OfferStatus::REVISION].include?(status)

          return :ended if [Enums::OfferStatus::ARCHIVED, Enums::OfferStatus::EXPIRED].include?(status)

          return :trash if [Enums::OfferStatus::DELETED].include?(status)

          return :ended if [Enums::OfferStatus::DRAFT].include?(status)

          return "update-key" if error?

          :verify if warning?
        end

        def error?
          [Enums::OfferStatus::CHANGES_REQUIRED, Enums::OfferStatus::PUBLISHED_CHANGES_REQUIRED].include?(status)
        end

        def neutral?
          [Enums::OfferStatus::ARCHIVED, Enums::OfferStatus::DELETED, Enums::OfferStatus::DRAFT].include?(status)
        end

        def success?
          model.status_active?
        end

        def warning?
          [Enums::OfferStatus::VERIFYING, Enums::OfferStatus::PUBLISHED_VERIFYING].include?(status)
        end

        def status
          model.status
        end
      end
    end
  end
end
