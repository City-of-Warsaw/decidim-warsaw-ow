# frozen_string_literal: true

require "rails"
require "decidim/core"
require "decidim/volunteering/news/content_blocks/registry_manager"

module Decidim
  module Volunteering
    module News
      # This is the engine that runs on the public interface of News.
      class Engine < ::Rails::Engine
        isolate_namespace Decidim::Volunteering::News

        routes do
          resources :news, path: "aktualnosci", only: [:index, :show]
        end

        initializer "decidim_news.webpacker.assets_path" do
          Decidim.register_assets_path File.expand_path("app/packs", root)
        end

        initializer "decidim_news.add_routes" do
          Rails.application.routes.append do
            extend Decidim::Routes::LocaleRedirects
            scope "/:locale", **locale_scope_options do
              mount Decidim::Volunteering::News::Engine, at: "/"
            end
            get "/aktualnosci", to: redirect(&locale_redirector("/aktualnosci"))
            get "/aktualnosci/*rest", to: redirect { |params, request| locale_redirector("/aktualnosci/#{params[:rest]}").call(params, request) }
          end
        end

        initializer "decidim_volunteering_news.add_cells_view_paths" do
          Cell::ViewModel.view_paths << File.expand_path("#{Decidim::Volunteering::News::Engine.root}/app/cells")
          Cell::ViewModel.view_paths << File.expand_path("#{Decidim::Volunteering::News::Engine.root}/app/views") # for partials
        end

        initializer "decidim_volunteering_news.content_blocks" do
          Decidim::Volunteering::News::ContentBlocks::RegistryManager.register!
        end
      end
    end
  end
end
