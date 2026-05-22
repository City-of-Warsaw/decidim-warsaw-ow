# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module ContentBlocks
      class RegistryManager

        def self.register!
          Decidim.content_blocks.register(:homepage, :why_join_us) do |content_block|
            content_block.cell = "decidim/volunteering/content_blocks/why_join_us"
            content_block.public_name_key = "decidim.volunteering.content_blocks.why_join_us.name"

            content_block.settings_form_cell = "decidim/volunteering/content_blocks/why_join_us_settings_form"

            content_block.settings do |settings|
              settings.attribute :completed_events, type: :integer, default: 0
            end
          end

          Decidim.content_blocks.register(:homepage, :volunteering_banner) do |content_block|
            content_block.cell = "decidim/volunteering/content_blocks/volunteering_banner"
            content_block.public_name_key = "decidim.volunteering.content_blocks.volunteering_banner.name"
          end

          Decidim.content_blocks.register(:homepage, :how_to_start) do |content_block|
            content_block.cell = "decidim/volunteering/content_blocks/how_to_start"
            content_block.public_name_key = "decidim.volunteering.content_blocks.how_to_start.name"
            content_block.settings_form_cell = "decidim/volunteering/content_blocks/how_to_start_settings_form"

            content_block.settings do |settings|
              settings.attribute :url, type: :string, default: ""
            end
          end

          Decidim.content_blocks.register(:static_page, :council_accessibility_info) do |content_block|
            content_block.cell = "decidim/volunteering/content_blocks/council_accessibility_info"
            content_block.public_name_key = "decidim.volunteering.content_blocks.council_accessibility_info.name"
            content_block.settings_form_cell = "decidim/volunteering/content_blocks/council_accessibility_info_settings_form"

            content_block.settings do |settings|
              settings.attribute :accessibility_building_url, type: :string, default: ""
              settings.attribute :accessibility_building_url_external, type: :boolean, default: ""
              settings.attribute :accessibility_pjm_url, type: :string, default: ""
              settings.attribute :accessibility_pjm_url_external, type: :boolean, default: ""
              settings.attribute :accessibility_missing_url, type: :string, default: ""
              settings.attribute :accessibility_missing_url_external, type: :boolean, default: ""
            end
          end
        end
      end
    end
  end
end
