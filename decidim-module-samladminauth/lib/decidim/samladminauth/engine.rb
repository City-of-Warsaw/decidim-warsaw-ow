# frozen_string_literal: true

require "ruby-saml"

module Decidim
  module Samladminauth
    class Engine < ::Rails::Engine
      isolate_namespace Decidim::Samladminauth

      routes do
        get "/", to: "sessions#new", as: :new_session
        post "/callback", to: "sessions#create", as: :callback
        get "/callback", to: "sessions#create"
        get "/metadata", to: "sessions#metadata", as: :metadata
      end

      initializer "samladminauth.mount_routes" do
        Decidim::Core::Engine.routes do
          mount Decidim::Samladminauth::Engine, at: "/adlogin", as: :samladminauth
        end
      end

      # Assets are handled by Shakapacker in Rails 7, no Sprockets precompilation needed
      # initializer "samladminauth.assets" do |app|
      #   app.config.assets.precompile += %w[decidim_samladminauth_manifest.js]
      # end
    end
  end
end
