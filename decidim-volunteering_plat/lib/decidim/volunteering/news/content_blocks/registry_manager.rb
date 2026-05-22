# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module ContentBlocks
        class RegistryManager

          def self.register!
            Decidim.content_blocks.register(:homepage, :latest_news) do |content_block|
              content_block.cell = "decidim/volunteering/news/content_blocks/latest_news"
              content_block.public_name_key = "decidim.volunteering.news.content_blocks.latest_news.name"
            end
          end
        end
      end
    end
  end
end
