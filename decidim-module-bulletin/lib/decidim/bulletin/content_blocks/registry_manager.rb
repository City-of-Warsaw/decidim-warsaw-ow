# frozen_string_literal: true

module Decidim
  module Bulletin
    module ContentBlocks
      class RegistryManager
        def self.register!
          Decidim.content_blocks.register(:homepage, :bulletin_subscription) do |content_block|
            content_block.cell = "decidim/bulletin/content_blocks/bulletin_subscription"
            content_block.public_name_key = "decidim.bulletin.content_blocks.bulletin_subscription.name"
            content_block.settings_form_cell = "decidim/bulletin/content_blocks/bulletin_subscription_settings_form"

            content_block.settings do |settings|
              settings.attribute :bulletin_list_id, type: :integer, default: nil
              settings.attribute :title, type: :text, translated: true, default: lambda { Hash.new("") }
              settings.attribute :subtitle, type: :text, translated: true, default: lambda { Hash.new("") }
              settings.attribute :button_text, type: :text, translated: true, default: lambda { Hash.new("") }
            end
          end
        end
      end
    end
  end
end
