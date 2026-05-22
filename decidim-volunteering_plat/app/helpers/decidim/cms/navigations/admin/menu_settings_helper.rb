# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      module Admin
        module MenuSettingsHelper
          def menus_for_select
            @menus_for_select ||= Decidim::Cms::Navigations::OrganizationMenus.new(current_organization).query.map do |menu|
              [translated_attribute(menu.title), menu.id]
            end
          end

          def selected_menu(id)
            menus_for_select.select { |row| row[1] == id }.first
          end
        end
      end
    end
  end
end
