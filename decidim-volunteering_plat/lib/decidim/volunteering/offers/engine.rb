require "rails"
require "decidim/core"
require "decidim/volunteering/offers/content_blocks/registry_manager"
require "decidim/volunteering/offers/enums"

module Decidim
  module Volunteering
    module Offers
      # This is the engine that runs on the public interface of Offers.
      class Engine < ::Rails::Engine
        isolate_namespace Decidim::Volunteering::Offers

        routes do
          resources :offers, only: [:show], path: "oferty" do
            collection do
              get :individuals, path: "indywidualne"
              get :groups, path: "grupowe"
            end
            resource :registration, only: [:new, :create], path: "rejestracja", path_names: { new: "" }
            resource :registration_confirmation, only: [:show], path: "potwierdzenie-rejestracji"
          end
          resource :offers_subscription, only: [:create, :update, :destroy], path: "subskrypcja-ofert" do
            collection do
              get :confirm, path: "potwierdzenie"
              post :confirm, path: "potwierdzenie"
              get :unsubscribe, path: "rezygnacja"
              delete :unsubscribe, path: "rezygnacja"
            end
          end
        end

        initializer "decidim_offers.mount_routes" do
          Rails.application.routes.append do
            extend Decidim::Routes::LocaleRedirects
            scope "/:locale", **locale_scope_options do
              mount Decidim::Volunteering::Offers::Engine, at: "/", as: "decidim_volunteering_offers"
            end
          end
        end

        initializer "decidim_volunteering_offers.register_resources" do
          Rails.logger.info "Registering resource volunteering_offer"
          Decidim.register_resource(:volunteering_offer) do |resource|
            resource.model_class_name = "Decidim::Volunteering::Offer"
            resource.card = "decidim/volunteering/offers/offer"
            resource.searchable = true
          end
        end

        initializer "decidim_offers.webpacker.assets_path" do
          Decidim.register_assets_path File.expand_path("app/packs", root)
        end

        initializer "decidim_offers.add_cells_view_paths" do
          Cell::ViewModel.view_paths << File.expand_path("#{Decidim::Volunteering::Offers::Engine.root}/app/cells")
          Cell::ViewModel.view_paths << File.expand_path("#{Decidim::Volunteering::Offers::Engine.root}/app/views")
        end

        initializer "decidim_offers.register_icons" do
          Decidim.icons.register(name: "information-line", icon: "information-line", category: "system", description: "", engine: :core)
          Decidim.icons.register(name: "arrow-right-line", icon: "arrow-left-right-line", category: "system", description: "", engine: :core)
        end

        initializer "decidim_offers.register_content_blocks" do
          Decidim::Volunteering::Offers::ContentBlocks::RegistryManager.register!
        end
      end
    end
  end
end
