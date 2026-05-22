# frozen_string_literal: true

module Decidim
  module Bulletin
    module ContentBlocks
      # Cell for rendering the bulletin subscription settings form.
      class BulletinSubscriptionSettingsFormCell < Decidim::ViewModel
        include Decidim::TranslationsHelper

        alias form model

        def show
          render
        end

        delegate :available_locales, to: :current_organization

        def current_organization
          context&.dig(:current_organization) || Decidim::Organization.first
        end

        def content_block
          options[:content_block]
        end

        def bulletin_lists_for_select
          @bulletin_lists_for_select ||= Decidim::Bulletin::List.where(organization: current_organization).map do |list|
            [list.name, list.id]
          end
        rescue StandardError
          []
        end

        # Initialize the translated fields with default values if they're empty
        def initialize_translated_fields
          available_locales.each do |locale|
            content_block.settings.title = {} unless content_block.settings.title.is_a?(Hash)
            content_block.settings.subtitle = {} unless content_block.settings.subtitle.is_a?(Hash)
            content_block.settings.button_text = {} unless content_block.settings.button_text.is_a?(Hash)

            content_block.settings.title[locale.to_s] ||= ""
            content_block.settings.subtitle[locale.to_s] ||= ""
            content_block.settings.button_text[locale.to_s] ||= ""
          end
        end
      end
    end
  end
end
