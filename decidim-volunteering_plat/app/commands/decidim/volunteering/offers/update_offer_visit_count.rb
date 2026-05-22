# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class UpdateOfferVisitCount < Decidim::Command

        # Initializes the UpdateOfferVisitCount command
        #
        # offer_id  - offer ID
        def initialize(offer_id)
          @offer_id = offer_id
        end

        # Executes the command. Broadcasts these events:
        #
        # :ok when visits counter has been updated successfully
        def call
          Decidim::Volunteering::Offer.increment_counter(:visits, @offer_id)

          broadcast(:ok)
        end
      end
    end
  end
end
