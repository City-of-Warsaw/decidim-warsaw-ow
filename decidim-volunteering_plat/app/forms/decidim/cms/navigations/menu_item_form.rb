# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class MenuItemForm < Form
        include TranslatableAttributes
        include TranslationsHelper

        translatable_attribute :title, String

        attribute :id, Integer
        attribute :url, String
        attribute :external_link, Boolean, default: false
        attribute :position, Integer
        attribute :deleted, Boolean, default: false
        attribute :created_at, Integer
        attribute :decidim_menu_id, Integer
        attribute :decidim_menu_item_parent_id, Integer
        attribute :decidim_menu_item_temp_id, Integer
        attribute :decidim_menu_item_parent_temp_id, Integer

        validates :title, translatable_presence: true

        def to_param
          return id if id.present?

          "menu-item-id"
        end
      end
    end
  end
end
