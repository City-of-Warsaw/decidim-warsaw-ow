# frozen_string_literal: true

require "rails"
require "decidim/core"

module Decidim
  module RestApi
    # This is the engine that runs on the public interface of rest_api.
    class AdminEngine < ::Rails::Engine
      isolate_namespace Decidim::RestApi::Admin

      routes do
        resources :api_keys, except: [:show]

        root to: "api_keys#index"
      end

      initializer "decidim.rest_api.append_routes" do
        Decidim::Admin::Engine.routes do
          Decidim::AdminDashboardRoutes.constrain(self) do
            mount AdminEngine => "/rest_api", as: "decidim_admin_rest_api"
          end
        end
      end

      initializer "decidim.rest_api.add_menu_item" do
        Decidim.menu :admin_menu do |menu|
          menu.add_item :keys,
                        I18n.t("menu.rest_api", scope: "decidim.admin"),
                        decidim_admin_rest_api.api_keys_path,
                        icon_name: "key-line",
                        position: 100,
                        if: current_user.admin?
        end
      end

      initializer "decidim_institutions.register_icons" do
        Decidim.icons.register(name: "key-line", icon: "key-line", category: "system", description: "", engine: :core)
      end

      def load_seed
        nil
      end

      paths["db/migrate"] = nil
      paths["lib/tasks"] = nil
    end
  end
end
