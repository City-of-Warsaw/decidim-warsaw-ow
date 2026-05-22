# frozen_string_literal: true

require "rails"
require "decidim/core"

module Decidim
  module Bulletin
    # This is the engine that runs on the public interface of bulletin.
    class Engine < ::Rails::Engine
      isolate_namespace Decidim::Bulletin

      routes do
        # Add engine routes here
        resource :my_subscriptions, only: [:show, :update], controller: "my_subscriptions"

        # Anonymous subscription route
        post "subscription/subscribe", controller: "subscription#subscribe", as: :subscription_subscribe
        get "subscription/confirm", controller: "subscription#confirm_subscription", as: :subscription_confirm

        # Unsubscribe route
        get "unsubscribe/:token", to: "unsubscribe#show", as: :unsubscribe

        # Email tracking routes
        get "/track/:campaign_id/:subscription_id/open", to: "tracking#track_open", as: :track_open
        get "/track/:campaign_id/:subscription_id/click", to: "tracking#track_click", as: :track_click

        # Legacy route - will redirect to the new path
        resource :newsletter_lists, only: [:show, :update], controller: "my_subscriptions"
      end

      initializer "Newsletter.webpacker.assets_path" do
        Decidim.register_assets_path File.expand_path("app/packs", root)
      end

      initializer "Newsletter.load_decorators" do
        config.to_prepare do
          Dir.glob("#{Engine.root}/app/decorators/**/*_decorator*.rb").each do |decorator|
            load decorator
          end
        end
      end

      initializer "Newsletter.mount_routes" do
        Decidim::Core::Engine.routes do
          mount Decidim::Bulletin::Engine => "/bulletin"
        end
      end

      initializer "Newsletter.register_helpers" do
        config.to_prepare do
          ActionView::Base.include Decidim::Bulletin::ApplicationHelper
        end
      end

      initializer "Newsletter.add_cells_view_paths" do
        Cell::ViewModel.view_paths << File.expand_path("#{Decidim::Bulletin::Engine.root}/app/cells")
      end

      initializer "bulletin.register_content_blocks" do
        require_dependency "#{Decidim::Bulletin::Engine.root}/lib/decidim/bulletin/content_blocks/registry_manager"
        Decidim::Bulletin::ContentBlocks::RegistryManager.register!
      end
    end
  end
end
