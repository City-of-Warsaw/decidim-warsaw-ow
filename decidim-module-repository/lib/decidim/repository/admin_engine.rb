# frozen_string_literal: true

module Decidim
  module Repository
    # This is the engine that runs on the public interface of `Repository`.
    class AdminEngine < ::Rails::Engine
      isolate_namespace Decidim::Repository::Admin

      paths["db/migrate"] = nil
      paths["lib/tasks"] = nil

      routes do
        scope :repository do
          scope :files do
            resource :multiple_upload, only: [:new, :create]
            delete :bulk_delete, controller: "files"
          end
          scope :files do
            get :files_list, controller: "files"
          end
          scope :folders do
            get :folder_list, controller: "folders"
          end
          resources :files
          resources :folders do
            resource :multiple_upload, only: [:new, :create]
            resources :files
          end
        end
      end

      initializer "decidim_repository.webpacker.assets_path" do
        Decidim.register_assets_path File.expand_path("app/packs", root)
      end

      initializer "decidim_repository.admin_mount_routes" do
        Decidim::Admin::Engine.routes do
          Decidim::AdminDashboardRoutes.constrain(self) do
            mount Decidim::Repository::AdminEngine, at: "/", as: "decidim_admin_repository"
          end
        end
      end

      initializer "decidim_repository.admin_menu" do
        Decidim.menu :admin_menu do |menu|
          menu.add_item :repository,
                        I18n.t("menu.repository.repository", scope: "decidim.admin"),
                        decidim_admin_repository.files_path,
                        icon_name: "folder-image-line",
                        position: 50,
                        active: is_active_link?(decidim_admin_repository.files_path, :inclusive) ||
                          is_active_link?(decidim_admin_repository.folders_path, :inclusive),
                        if: current_user.admin?
        end

        Decidim.menu :admin_repository_menu do |menu|
          menu.add_item :files,
                        I18n.t("menu.repository.files", scope: "decidim.admin"),
                        decidim_admin_repository.files_path,
                        icon_name: "file-line",
                        position: 50,
                        active: is_active_link?(decidim_admin_repository.files_path),
                        if: current_user.admin?

          menu.add_item :folders,
                        I18n.t("menu.repository.folders", scope: "decidim.admin"),
                        decidim_admin_repository.folders_path,
                        icon_name: "folders-line",
                        position: 50,
                        active: is_active_link?(decidim_admin_repository.folders_path, :inclusive),
                        if: current_user.admin?
        end
      end

      def load_seed
        nil
      end
    end
  end
end
