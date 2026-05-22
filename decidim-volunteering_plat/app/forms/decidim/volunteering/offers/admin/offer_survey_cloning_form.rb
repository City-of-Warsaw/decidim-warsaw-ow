# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferSurveyCloningForm < Decidim::Form

          attribute :decidim_volunteering_offer_id, Integer
        end
      end
    end
  end
end
