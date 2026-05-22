# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    # This is the engine that runs on the public interface of `VolunteeringPlat` administration.
    class AdminEngine < ::Rails::Engine
      isolate_namespace Decidim::VolunteeringPlat::Admin

      paths["db/migrate"] = nil
      paths["lib/tasks"] = nil

      # Add admin engine routes here
      routes do
        # root to: "volunteering_plat#index"
      end

      initializer "decidim_volunteering_plat.overrides", after: "decidim.action_controller" do
        config.to_prepare do
          Decidim::Admin::LogsController.include(Decidim::Admin::LogsControllerExtended)
          Decidim::Log::UserPresenter.include(Decidim::Log::UserPresenterExtended)
        end
      end

      initializer "decidim_volunteering_plat.overrides", after: "decidim_admin.menu" do
        config.to_prepare do
          Decidim.menu :admin_menu do |menu|
            menu.move :static_pages, before: :moderations
            menu.move :knowledge, after: :static_pages
            menu.move :news, after: :knowledge
            menu.move :impersonatable_users, after: :news
            menu.move :institutions, after: :impersonatable_users
            menu.move :newsletter, after: :institutions
            menu.move :repository, after: :newsletter
            menu.move :redirects, after: :repository
            menu.move :logs, after: :redirects
            menu.move :menus, after: :logs
            menu.move :tutorials, after: :menus
            menu.move :edit_organization, after: :tutorials
            menu.move :moderations, after: :edit_organization
          end
        end
      end

      def load_seed
        nil
      end
    end
  end
end
