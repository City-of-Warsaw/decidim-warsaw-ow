# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module ContentBlocks
        class RegistryManager

          def self.register!
            Decidim.content_blocks.register(:homepage, :offer_categories) do |content_block|
              content_block.cell = "decidim/volunteering/offers/content_blocks/offer_categories"
              content_block.public_name_key = "decidim.volunteering.offers.content_blocks.offer_categories.name"
            end
            Decidim.content_blocks.register(:homepage, :individual_offers) do |content_block|
              content_block.cell = "decidim/volunteering/offers/content_blocks/individual_offers"
              content_block.public_name_key = "decidim.volunteering.offers.content_blocks.individual_offers.name"
            end
            Decidim.content_blocks.register(:homepage, :group_offers) do |content_block|
              content_block.cell = "decidim/volunteering/offers/content_blocks/group_offers"
              content_block.public_name_key = "decidim.volunteering.offers.content_blocks.group_offers.name"
            end
          end
        end
      end
    end
  end
end
