# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OffersMapCell < Decidim::ViewModel
        include Decidim::MapHelper
        include Decidim::VolunteeringPlat::DataFormattingHelper

        def offers
          model
        end
      end
    end
  end
end
