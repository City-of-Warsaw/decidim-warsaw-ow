# frozen_string_literal: true

module Decidim
  module Volunteering
    module Utils
      # This is the engine that runs on the public interface of `Offers`.
      class AdminEngine < ::Rails::Engine
        isolate_namespace Decidim::Volunteering::Utils::Admin

        routes do
          scope :utils do
            resource :geocoding, only: [], controller: "geocoding" do
              member do
                get :geocode, as: "geocode_address"
              end
            end
          end
        end

        initializer "decidim_volunteering_admin_utils.add_routes" do
          Decidim::Admin::Engine.routes do
            Decidim::AdminDashboardRoutes.constrain(self) do
              mount Decidim::Volunteering::Utils::AdminEngine, at: "/volunteering", as: "decidim_admin_volunteering_utils"
            end
          end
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
