# frozen_string_literal: true

require "rails"
require "decidim/core"

module Decidim
  module Ldapadminauth
    # This is the engine that runs on the public interface of ldapadminauth.
    class Engine < ::Rails::Engine
      isolate_namespace Decidim::Ldapadminauth

      routes do
        get "/adlogin", to: "sessions#new",  as: :render_ad_sign_in   # GET /login calls SessionsController#new
        post "/adlogin", to: "sessions#create", as: :ad_sign_in     # POST /login calls SessionsController#create
      end

      initializer "ldapadminauth.webpacker.assets_path" do
        Decidim.register_assets_path File.expand_path("app/packs", root)
      end

      initializer "ldapadminauth.append_routes", after: :load_config_initializers do |_app|
        Rails.application.routes.append do
          mount Decidim::Ldapadminauth::Engine => "/"
        end
      end

    end
  end
end
