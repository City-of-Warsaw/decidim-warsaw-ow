# frozen_string_literal: true

require "rails"
require "decidim/core"

module Decidim
  module Cms
    module Navigations
      class AdminEngine < ::Rails::Engine
        isolate_namespace Decidim::Cms::Navigations::Admin

        routes do
          scope :knowledge do
            patch :bulk_soft_delete, controller: "knowledge"
            patch :bulk_restore, controller: "knowledge"
            delete :bulk_delete, controller: "knowledge"
          end
          scope "/admin" do
            resources :menus
            resource :menu_settings, only: [:show, :update]
            resources :tutorials, only: [:index]
            resources :knowledge, only: [:index, :new, :create, :edit, :update, :destroy] do
              member do
                patch :move_up
                patch :move_down
                patch :toggle_privacy
                patch :archive
                patch :soft_delete
                patch :restore
                get :clone
                get :copy_to_news
              end

              resources :versions, only: [:show], controller: "knowledge_versions" do
                patch :restore
              end

              collection do
                get :manage_trash, to: "knowledge#manage_trash"
              end

              collection do
                get :archived, to: "knowledge#archived"
              end
            end
            resources :knowledge_categories, path: "knowledge/categories", controller: "knowledge_categories" do
              member do
                patch :move_up
                patch :move_down
              end
            end
            resources :volunteers_data, path: "volunteers_data", controller: "volunteers_data", only: [:index, :show] do
              collection do
                get :export_all_volunteers
              end
              member do
                get :export_volunteer_data
              end
            end
          end
        end

        initializer "decidim_cms_navigations.initialize_admin_menu" do
          Decidim.menu :admin_menu do |menu|
            menu.add_item :menus,
                          I18n.t("menu.menu", scope: "decidim.admin"),
                          decidim_cms_navigations_admin.menus_path,
                          icon_name: "menu-2-line",
                          position: 50,
                          if: current_user.admin?
            menu.add_item :knowledge,
                          I18n.t("knowledge.title", scope: "decidim.admin"),
                          decidim_cms_navigations_admin.knowledge_index_path,
                          ow_icon_name: "menu-knowledge-base",
                          if: current_user.admin?
            menu.add_item :tutorials,
                          I18n.t("tutorial.title", scope: "decidim.admin"),
                          decidim_cms_navigations_admin.tutorials_path,
                          icon_name: "information-line",
                          if:
                            current_user.admin? ||
                            (current_user.roles.include?("vplat_organizer") &&
                            current_user.respond_to?(:institution) &&
                            current_user.institution.present?)
            menu.add_item :volunteers_data,
                          I18n.t("volunteers_data.title", scope: "decidim.admin"),
                          decidim_cms_navigations_admin.volunteers_data_path,
                          icon_name: "team-line",
                          position: 99,
                          if: current_user.admin?
          end
        end

        initializer "decidim_cms_navigations.append_routes", after: :load_config_initializers do |_app|
          Rails.application.routes.append do
            Decidim::AdminDashboardRoutes.constrain(self) do
              extend Decidim::Routes::LocaleRedirects
              scope "/:locale", **locale_scope_options do
                mount Decidim::Cms::Navigations::AdminEngine => "/"
              end
            end
          end
        end

        paths["db/migrate"] = nil
        paths["lib/tasks"] = nil
      end
    end
  end
end
