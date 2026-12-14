# frozen_string_literal: true

require "rails"
require "decidim/core"

module Decidim
  module RestApi
    # This is the engine that runs on the public interface of rest_api.
    class Engine < ::Rails::Engine
      isolate_namespace Decidim::RestApi

      routes do
        scope "/rest-api" do
          namespace "v1" do
            resources :events, only: [:index, :show]
            resources :offers, only: [:index, :show]
            resources :organizations, only: [:index, :show]
            get "statistics/snapshots", to: "statistics#snapshots"
            get "statistics/totals", to: "statistics#totals"
          end
        end
      end

      initializer "decidim.rest_api.append_routes" do
        Core::Engine.routes do
          mount Decidim::RestApi::Engine => "/"
        end
      end
    end
  end
end
