# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      # This is the engine that runs on the public interface of `News`.
      class AdminEngine < ::Rails::Engine
        isolate_namespace Decidim::Volunteering::News::Admin

        routes do
          scope :news do
            patch :bulk_soft_delete, controller: "news"
            patch :bulk_restore, controller: "news"
            delete :bulk_delete, controller: "news"
            resources :archived, controller: "news_archived", as: "archived_news", only: [:index] do
              patch :restore
            end
          end
          resources :news do
            member do
              patch :archive
              get :clone
              get :copy_to_knowledge_base
            end
            resource :publish, controller: "news_publications", only: [:create, :destroy]
            resources :versions, only: [:show], controller: "news_versions" do
              patch :restore
            end

            member do
              patch :soft_delete
              patch :restore
            end

            collection do
              get :manage_trash, to: "news#manage_trash"
            end
          end
          root to: "news#index"
        end

        initializer "decidim_news.admin_mount_routes" do
          Decidim::Admin::Engine.routes do
            Decidim::AdminDashboardRoutes.constrain(self) do
              mount Decidim::Volunteering::News::AdminEngine, at: "/", as: "decidim_admin_volunteering_news"
            end
          end
        end

        initializer "decidim_news.admin_menu" do
          Decidim.menu :admin_menu do |menu|
            ::Decidim.permissions_registry.chain_for(::Decidim::Admin::ApplicationController) << ::Decidim::Volunteering::News::Permissions
            menu.add_item :news,
                          I18n.t("menu.news.news", scope: "decidim.admin"),
                          decidim_admin_volunteering_news.news_index_path,
                          ow_icon_name: "menu-news",
                          position: 10,
                          active: is_active_link?(decidim_admin_volunteering_news.news_index_path),
                          if: current_user.admin?
          end
        end

        initializer "decidim_news.admin_news_menu" do
          Decidim.menu :admin_news_menu do |menu|
            ::Decidim.permissions_registry.chain_for(::Decidim::Admin::ApplicationController) << ::Decidim::Volunteering::News::Permissions
            menu.add_item :active_news,
                          I18n.t("menu.news.active", scope: "decidim.admin"),
                          decidim_admin_volunteering_news.news_index_path,
                          position: 10,
                          icon_name: "article-line",
                          active: is_active_link?(decidim_admin_volunteering_news.news_index_path, :exclusive),
                          if: current_user.admin?
            menu.add_item :archived_news,
                          I18n.t("menu.news.archive", scope: "decidim.admin"),
                          decidim_admin_volunteering_news.archived_news_index_path,
                          position: 15,
                          icon_name: "archive-line",
                          active: is_active_link?(decidim_admin_volunteering_news.archived_news_index_path, :exclusive),
                          if: current_user.admin?
            menu.add_item :trash_news,
                          I18n.t("menu.news.trash", scope: "decidim.admin"),
                          decidim_admin_volunteering_news.manage_trash_news_index_path,
                          position: 20,
                          icon_name: "delete-bin-line",
                          active: is_active_link?(decidim_admin_volunteering_news.manage_trash_news_index_path, :exclusive),
                          if: current_user.admin?
          end
        end

        initializer "decidim_offers.register_icons" do
          Decidim.icons.register(name: "article-line", icon: "article-line", category: "system", description: "", engine: :core)
          Decidim.icons.register(name: "replay-5-line", icon: "replay-5-line", category: "system", description: "", engine: :core)
        end

        paths["db/migrate"] = nil
        paths["lib/tasks"] = nil

        def load_seed
          nil
        end
      end
    end
  end
end
