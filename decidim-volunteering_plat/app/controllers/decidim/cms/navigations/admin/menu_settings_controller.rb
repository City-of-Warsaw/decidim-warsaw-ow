# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      module Admin
        class MenuSettingsController < ApplicationController
          layout "decidim/admin/menus"

          helper_method :menus

          helper Admin::MenuSettingsHelper

          def show
            enforce_permission_to(:manage, :menus)
            @menu_settings_form = form(Decidim::Cms::Navigations::MenuSettingsForm).from_params(selected_menus)
          end

          def update
            enforce_permission_to(:manage, :menus)
            @menu_settings_form = form(Decidim::Cms::Navigations::MenuSettingsForm).from_params(params)

            UpdateMenuSettings.call(@menu_settings_form) do
              on(:ok) do
                redirect_to menu_settings_path
              end

              on(:invalid) do
                render :show
              end
            end
          end

          private

          def selected_menus
            {
              site_header_menu_id: Decidim::Cms::Navigations::OrganizationHeaderMenu.new(current_organization).query,
              site_footer_menu_id: Decidim::Cms::Navigations::OrganizationFooterMenu.new(current_organization).query
            }
          end
        end
      end
    end
  end
end
