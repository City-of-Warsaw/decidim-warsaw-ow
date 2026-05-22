# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class MenuItem < ApplicationRecord
        self.table_name = "decidim_navigations_menu_items"

        include Decidim::TranslatableResource

        translatable_fields :title

        before_update :prevent_update_created_at

        validates :title, presence: true

        belongs_to :menu,
                   foreign_key: "decidim_menu_id",
                   class_name: "Decidim::Cms::Navigations::Menu"

        has_many :menu_items,
                 foreign_key: "decidim_menu_item_parent_id",
                 class_name: "Decidim::Cms::Navigations::MenuItem",
                 dependent: :destroy

        belongs_to :parent,
                   foreign_key: "decidim_menu_item_parent_id",
                   class_name: "Decidim::Cms::Navigations::MenuItem",
                   optional: true

        def prevent_update_created_at
          self.created_at = created_at_was if created_at_changed?
        end
      end
    end
  end
end
