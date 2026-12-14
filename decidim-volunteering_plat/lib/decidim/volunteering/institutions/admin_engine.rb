# frozen_string_literal: true

require "decidim/volunteering/institutions/menu"

module Decidim
  module Volunteering
    module Institutions
      class AdminEngine < ::Rails::Engine
        isolate_namespace Decidim::Volunteering::Institutions::Admin

        routes do
          resources :institutions, only: [:index, :show, :edit, :update, :destroy] do
            collection do
              get :search
              get :export
            end
            member do
              get :coordinators
              get :new_coordinator_invitation
              post :send_coordinator_invitation
              post :resend_invitation
              delete :remove_coordinator
              patch :approve
              patch :reject
              patch :request_changes
              patch :reset_countdown
              get :version_diff
            end
          end
          scope :institutions do
            get "dashboard", to: "dashboard#index"
          end
        end

        initializer "decidim_institutions.admin_mount_routes" do
          Decidim::Admin::Engine.routes do
            Decidim::AdminDashboardRoutes.constrain(self) do
              mount Decidim::Volunteering::Institutions::AdminEngine, at: "/volunteering", as: "decidim_admin_volunteering_institutions"
            end
          end
        end

        initializer "decidim_institutions.admin_menu" do
          Decidim.menu :admin_menu do |menu|
            ::Decidim.permissions_registry.chain_for(::Decidim::Admin::ApplicationController) << ::Decidim::Volunteering::Institutions::Permissions

            menu.add_item :institutions,
                          I18n.t("menu.institutions.institutions", scope: "decidim.admin"),
                          decidim_admin_volunteering_institutions.institutions_path,
                          ow_icon_name: "menu-organizations",
                          position: 20,
                          if: current_user.admin?
          end

          Decidim::Volunteering::Institutions::Menu.register_institution_menu!
        end

        initializer "decidim_institutions.admin_menu_2" do
          Decidim.menu :admin_menu do |menu|
            ::Decidim.permissions_registry.chain_for(::Decidim::Admin::ApplicationController) << ::Decidim::Volunteering::Institutions::Permissions
            menu.add_item :my_institution,
                          I18n.t("menu.institutions.my_institution", scope: "decidim.admin"),
                          decidim_admin_volunteering_institutions.institutions_path,
                          icon_name: "building-line",
                          position: 21,
                          if:
                            !current_user.admin? &&
                              current_user.roles.include?("vplat_organizer") &&
                              current_user.respond_to?(:institution) &&
                              current_user.institution.present?
            end
          end

        paths["db/migrate"] = nil
        paths["lib/tasks"] = nil

        initializer "decidim_institutions.register_icons" do
          Decidim.icons.register(name: "building-line", icon: "building-line", category: "system", description: "", engine: :core)
          Decidim.icons.register(name: "information-line", icon: "information-line", category: "system", description: "", engine: :core)
          Decidim.icons.register(name: "pencil-line", icon: "pencil-line", category: "system", description: "", engine: :core)
          Decidim.icons.register(name: "team-line", icon: "team-line", category: "system", description: "", engine: :core)
          Decidim.icons.register(name: "eye-line", icon: "eye-line", category: "system", description: "", engine: :core)
          Decidim.icons.register(name: "refresh", icon: "refresh", category: "system", description: "", engine: :core)
        end
      end
    end
  end
end
