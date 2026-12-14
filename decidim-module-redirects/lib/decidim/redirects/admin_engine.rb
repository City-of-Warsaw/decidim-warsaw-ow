# frozen_string_literal: true

module Decidim
  module Redirects
    # This is the engine that runs on the public interface of `decidim-plans`.
    class AdminEngine < ::Rails::Engine
      isolate_namespace Decidim::Redirects::Admin

      paths["db/migrate"] = nil
      paths["lib/tasks"] = nil

      routes do
        resources :redirections, except: [:show]

        root to: "redirections#index"
      end

      initializer "decidim_redirects.admin_mount_routes" do
        # Admin is mounted at /:locale/admin. A Core mount at /admin/redirects
        # loses to Decidim's /admin/*rest locale redirect.
        Decidim::Admin::Engine.routes do
          Decidim::AdminDashboardRoutes.constrain(self) do
            mount Decidim::Redirects::AdminEngine, at: "/redirects", as: "decidim_admin_redirects"
          end
        end
      end

      Decidim.icons.register(name: "arrow-go-forward-line", icon: "arrow-go-forward-line", category: "system", description: "", engine: :redirects)

      initializer "decidim_redirects.admin_menu" do
        Decidim.menu :admin_menu do |menu|
          menu.add_item :redirects,
                        I18n.t("menu.redirects", scope: "decidim.redirects"),
                        decidim_admin_redirects.redirections_path,
                        icon_name: "arrow-go-forward-line",
                        position: 4.1,
                        active: :inclusive,
                        if: allowed_to?(:update, :organization, organization: current_organization)
        end
      end
    end
  end
end
