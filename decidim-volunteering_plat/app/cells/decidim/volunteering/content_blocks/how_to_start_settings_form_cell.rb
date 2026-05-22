# frozen_string_literal: true

module Decidim
  module Volunteering
    module ContentBlocks
      class HowToStartSettingsFormCell < Decidim::ViewModel

        alias form model

        def content_block
          options[:content_block]
        end

        def label
          I18n.t("decidim.volunteering.content_blocks.how_to_start.settings.url")
        end
      end
    end
  end
end
