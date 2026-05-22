# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      module NavigationHelper
        extend ActiveSupport::Concern

        included do
          include Admin::AdminMenuHelper

          helper_method :header_navigation, :footer_navigation, :request_url, :is_active?

          def header_navigation
            menu = OrganizationHeaderMenu.new(current_organization).query
            get_tree_menu(menu)
          end

          def footer_navigation
            menu = OrganizationFooterMenu.new(current_organization).query
            get_tree_menu(menu)
          end

          def is_active?(nav_item)
            current_path = normalize_path(request.fullpath)
            nav_item_path = normalize_path(nav_item)
            current_path == nav_item_path
          end

          private

          def normalize_path(url_or_path)
            return url_or_path if url_or_path.size <= 1

            url_or_path.gsub(%r{(/*)$}, "")
          end

          def get_tree_menu(menu)
            return [] if menu.nil?

            build_menu_tree(menu.menu_items)
          end
        end
      end
    end
  end
end
