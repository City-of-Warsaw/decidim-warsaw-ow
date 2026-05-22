# frozen_string_literal: true

require "rails"
require "decidim/core"

module Decidim
  module Repository
    # This is the engine that runs on the public interface of repository.
    class Engine < ::Rails::Engine
      isolate_namespace Decidim::Repository

      routes do
        get '/repository/blobs/:signed_id/*filename', to: "blobs#show", as: :blob
      end

      initializer "decidim_repository.webpacker.assets_path" do
        Decidim.register_assets_path File.expand_path("app/packs", root)
      end

      initializer "decidim_repository.register_icons" do
        Decidim.icons.register(name: "clipboard-line", icon: "clipboard-line", category: "system", description: "", engine: :core)
        Decidim.icons.register(name: "file-line", icon: "file-line", category: "system", description: "", engine: :core)
        Decidim.icons.register(name: "folder-line", icon: "folder-line", category: "system", description: "", engine: :core)
        Decidim.icons.register(name: "folder-image-line", icon: "folder-image-line", category: "system", description: "", engine: :core)
        Decidim.icons.register(name: "folders-line", icon: "folders-line", category: "system", description: "", engine: :core)
      end

      initializer "decidim_repository.register_resources" do
        Decidim.register_resource(:repository_file) do |resource|
          resource.model_class_name = "Decidim::Repository::File"
          resource.card = "decidim/repository/file"
          resource.searchable = true
        end
      end

      initializer "decidim_repository.admin_mount_routes" do
        Rails.application.routes.append do
          mount Decidim::Repository::Engine, at: "/"
        end
      end
    end
  end
end
