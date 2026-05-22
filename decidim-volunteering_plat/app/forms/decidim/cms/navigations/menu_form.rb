# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class MenuForm < Form
        include TranslatableAttributes
        include TranslationsHelper

        alias user current_user

        translatable_attribute :title, String

        attribute :menu_items, [MenuItemForm]

        validates :title, translatable_presence: true
      end
    end
  end
end
