# frozen_string_literal: true

module Decidim
  module Volunteering
    module ContentBlocks
      class HowToStartCell < Decidim::ViewModel

        def scope
          "decidim.volunteering.content_blocks.how_to_start"
        end

        def url
          model.settings.url.to_s.strip.presence || decidim.root_path
        end
      end
    end
  end
end
