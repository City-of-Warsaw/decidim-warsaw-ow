# frozen_string_literal: true

module Decidim
  module Volunteering
    module ContentBlocks
      class WhyJoinUsSettingsFormCell < Decidim::ViewModel

        alias form model

        def content_block
          options[:content_block]
        end

        def label
          I18n.t("decidim.volunteering.content_blocks.why_join_us.completed_events")
        end
      end
    end
  end
end
