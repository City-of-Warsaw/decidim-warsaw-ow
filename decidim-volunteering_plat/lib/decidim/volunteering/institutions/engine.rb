require "rails"
require "decidim/core"
require "decidim/volunteering/institutions/enums"

module Decidim
  module Volunteering
    module Institutions
      class Engine < ::Rails::Engine
        isolate_namespace Decidim::Volunteering::Institutions

        routes do
          resources :institutions, path: "organizatorzy" do
            get :search, to: "institutions#search"
          end
        end

        initializer "decidim_institutions.mount_routes" do
          Rails.application.routes.append do
            extend Decidim::Routes::LocaleRedirects
            scope "/:locale", **locale_scope_options do
              mount Decidim::Volunteering::Institutions::Engine, at: "/", as: "decidim_volunteering_institutions"
            end
          end
        end
      end
    end
  end
end
