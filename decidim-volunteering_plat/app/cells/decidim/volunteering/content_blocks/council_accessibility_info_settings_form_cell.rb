# frozen_string_literal: true

module Decidim
  module Volunteering
    module ContentBlocks
      class CouncilAccessibilityInfoSettingsFormCell < Decidim::ViewModel

        alias form model

        def content_block
          options[:content_block]
        end

        def scope
          "decidim.volunteering.content_blocks.council_accessibility_info"
        end
      end
    end
  end
end
