# frozen_string_literal: true

require "rails"
require "decidim/core"

module Decidim
  module Cms
    module Navigations
      class Engine < ::Rails::Engine
        isolate_namespace Decidim::Cms::Navigations

        initializer "decidim_cms_navigations.add_cells_view_paths" do
          Cell::ViewModel.view_paths << File.expand_path("#{Decidim::Cms::Navigations::Engine.root}/app/cells")
          Cell::ViewModel.view_paths << File.expand_path("#{Decidim::Cms::Navigations::Engine.root}/app/views")
        end

        initializer "decidim_cms_navigations.webpacker.assets_path" do
          Decidim.register_assets_path File.expand_path("app/packs", root)
        end

        initializer "decidim_admin.register_icons" do
          Decidim.icons.register(name: "drag-drop-fill", icon: "drag-drop-fill", category: "system", description: "Drag and drop icon", engine: :admin)
          Decidim.icons.register(name: "delete-bin-line", icon: "delete-bin-line", category: "system", description: "Bin icon", engine: :admin)
          Decidim.icons.register(name: "settings-4-line", icon: "settings-4-line", category: "system", description: "Settings icon", engine: :admin)
          Decidim.icons.register(name: "menu-2-line", icon: "menu-2-line", category: "system", description: "Menu icon", engine: :core)
          Decidim.icons.register(name: "archive-2-line", icon: "archive-2-line", category: "system", description: "Knowledge icon", engine: :core)
          Decidim.icons.register(name: "arrow-up-line", icon: "arrow-up-line", category: "system", description: "Arrow up icon", engine: :core)
          Decidim.icons.register(name: "arrow-down-line", icon: "arrow-down-line", category: "system", description: "Arrow down icon", engine: :core)
          Decidim.icons.register(name: "add-line", icon: "add-line", category: "system", description: "Plus icon", engine: :core)
          Decidim.icons.register(name: "eye-line", icon: "eye-line", category: "system", description: "Eye icon", engine: :core)
          Decidim.icons.register(name: "eye-2-line", icon: "eye-2-line", category: "system", description: "Eye2 icon", engine: :core)
          Decidim.icons.register(name: "eye-close-fill", icon: "eye-close-fill", category: "system", description: "Eye close icon", engine: :core)
          Decidim.icons.register(name: "share-forward-line", icon: "share-forward-line", category: "system", description: "Share forward line icon", engine: :core)
          Decidim.icons.register(name: "question-line", icon: "question-line", category: "system", description: "question-line", engine: :core)
          Decidim.icons.register(name: "information-line", icon: "information-line", category: "system", description: "Tutorial icon", engine: :core)
        end

        initializer "decidim_cms_navigations.overrides", after: "decidim.action_controller" do
          config.to_prepare do
            DeviseController.include(Decidim::Cms::Navigations::SocialHelper)
            DeviseController.include(Decidim::Cms::Navigations::NavigationHelper)
            Decidim::ApplicationController.include(Decidim::Cms::Navigations::SocialHelper)
            Decidim::ApplicationController.include(Decidim::Cms::Navigations::NavigationHelper)
          end
        end

        paths["db/migrate"] = nil
        paths["lib/tasks"] = nil
      end
    end
  end
end
