# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class Menu < ApplicationRecord
        self.table_name = "decidim_navigations_menus"

        include Decidim::TranslatableResource

        translatable_fields :title

        validates :title, presence: true

        belongs_to :organization,
                   foreign_key: "decidim_organization_id",
                   class_name: "Decidim::Organization"

        belongs_to :user,
                   foreign_key: "decidim_user_id",
                   class_name: "Decidim::User"

        has_many :menu_items, -> { order position: :asc },
                 foreign_key: "decidim_menu_id",
                 class_name: "Decidim::Cms::Navigations::MenuItem",
                 dependent: :destroy,
                 inverse_of: :menu

        accepts_nested_attributes_for :menu_items, allow_destroy: true
      end
    end
  end
end
