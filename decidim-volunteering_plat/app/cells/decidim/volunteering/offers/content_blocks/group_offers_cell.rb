# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module ContentBlocks
        class GroupOffersCell < Decidim::ViewModel

          def initialize(*)
            super
            @unique_id = SecureRandom.hex(6)
          end

          def component_id
            "group-offers-#{@unique_id}"
          end

          def scope
            "decidim.volunteering.offers.content_blocks.group_offers"
          end

          def offers
            @offers ||= Decidim::Volunteering::Offers::PublicGroupsOffers
                          .new(current_organization)
                          .query
                          .limit(4)
                          .order(visibility_end_date: :asc)
          end
        end
      end
    end
  end
end
