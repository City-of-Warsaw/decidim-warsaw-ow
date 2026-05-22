# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      module Admin
        module AdminMenuHelper
          include FormFactory

          def build_menu_tree(menu_items, level = 0)
            grouped_items = menu_items.group_by { |item| item[:decidim_menu_item_parent_id] }

            build_tree = lambda do |parent_id, current_level|
              next_level = current_level + 1
              (grouped_items[parent_id] || []).map do |item|
                {
                  item:,
                  children: build_tree.call(item[:id] || item[:decidim_menu_item_temp_id], next_level),
                  level: next_level
                }
              end
            end

            build_tree.call(nil, level)
          end

          def blank_form_menu_item
            form(Decidim::Cms::Navigations::MenuItemForm).instance
          end

          def tabs_id_for_menu_item(menu_item)
            "menu_item_#{menu_item.to_param}"
          end
        end
      end
    end
  end
end
