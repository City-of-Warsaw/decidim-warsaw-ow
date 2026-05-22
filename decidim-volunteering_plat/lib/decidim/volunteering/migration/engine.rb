# frozen_string_literal: true

module Decidim
  module Volunteering
    module Migration
      class Engine < ::Rails::Engine
        isolate_namespace Decidim::Volunteering::Migration

        routes do
          resource :volunteer, only: [:show, :update], controller: "volunteer_migration"
          resource :organizer, only: [:show, :update], controller: "organizer_migration"
        end

        initializer "decidim_volunteering_migration.mount_routes" do |_app|
          Decidim::Core::Engine.routes do
            mount Decidim::Volunteering::Migration::Engine => "/migration", as: "decidim_volunteering_migration"
          end
        end
      end
    end
  end
end
