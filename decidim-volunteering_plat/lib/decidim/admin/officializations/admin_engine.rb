# frozen_string_literal: true

module Decidim
  module Admin
    module Officializations
      class AdminEngine < ::Rails::Engine
        isolate_namespace Decidim::Admin::Officializations

        paths["db/migrate"] = nil
        paths["lib/tasks"] = nil

        routes do
          scope "/admin" do
            resources :officializations, only: [:edit, :update] do
              member do
                get :edit_account
                patch :update_account
                put :update_account
                delete :remove_account
                delete :disable_multi_factor
                post :unlock_account
              end
            end
          end
        end

        def load_seed
          nil
        end

        initializer "decidim_admin.register_icons" do
          Decidim.icons.register(name: "user-unfollow-line", icon: "user-unfollow-line", category: "system", description: "User unfollow icon", engine: :admin)
          Decidim.icons.register(name: "lock-unlock-line", icon: "lock-unlock-line", category: "system", description: "Unlock user icon", engine: :admin)
        end

        initializer "decidim_admin.add_routes" do
          Rails.application.routes.append do
            Decidim::AdminDashboardRoutes.constrain(self) do
              extend Decidim::Routes::LocaleRedirects
              scope "/:locale", **locale_scope_options do
                mount Decidim::Admin::Officializations::AdminEngine, at: "/"
              end
            end
          end
        end

        initializer "decidim_admin.officializations_export_routes" do
          Decidim::Admin::Engine.routes do
            Decidim::AdminDashboardRoutes.constrain(self) do
              get "officializations/export", to: "officializations#export", as: :export_officializations
            end
          end
        end

        initializer "decidim_admin.overrides", after: "decidim.action_controller" do
          config.to_prepare do
            Decidim::Admin::UsersController.include(Decidim::Admin::UsersControllerExtended)
            Decidim::Admin::OfficializationsController.include(Decidim::Admin::Officializations::OfficializationsControllerExtended)
          end
        end
      end
    end
  end
end
