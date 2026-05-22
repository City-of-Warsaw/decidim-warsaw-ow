# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferMapCell < Decidim::ViewModel
        include Decidim::MapHelper

        alias address model
      end
    end
  end
end
