# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Enums
        module OfferRepositoryShareOption

          ALL = "all"

          NONE = "none"

          NARROW = "narrow"

          def self.options
            [NONE, ALL, NARROW]
          end
        end
      end
    end
  end
end
