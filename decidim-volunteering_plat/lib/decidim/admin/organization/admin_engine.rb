# frozen_string_literal: true

module Decidim
  module Admin
    module Organization
      class AdminEngine < ::Rails::Engine
        isolate_namespace Decidim::Admin::Organization

        paths["db/migrate"] = nil
        paths["lib/tasks"] = nil

        routes do
          scope "/admin/organization" do
            resources :partners
          end
        end

        def load_seed
          nil
        end

        initializer "decidim_admin.add_routes" do
          Rails.application.routes.append do
            Decidim::AdminDashboardRoutes.constrain(self) do
              extend Decidim::Routes::LocaleRedirects

              scope "/:locale", **locale_scope_options do
                mount Decidim::Admin::Organization::AdminEngine, at: "/"
              end
            end
          end
        end

        ## Partners menu item in the admin settings menu temporarily disabled - WUM-1917
        initializer "decidim_admin.add_admin_settings_menu" do
          Decidim.menu :admin_settings_menu do |menu|
            menu.add_item :partners,
                          I18n.t("menu.partners", scope: "decidim.admin"),
                          decidim_admin_organization.partners_path,
                          position: 50,
                          icon_name: "community-line",
                          if: false
          end
        end
      end
    end
  end
end
