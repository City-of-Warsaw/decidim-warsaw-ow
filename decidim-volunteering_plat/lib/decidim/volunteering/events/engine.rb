# frozen_string_literal: true

require "rails"
require "decidim/core"

module Decidim
  module Volunteering
    module Events
      class Engine < ::Rails::Engine
        isolate_namespace Decidim::Volunteering::Events

        routes do
          resources :events, only: [:show], path: "wydarzenia" do
            collection do
              get :organizer, path: "dla-organizatora"
              get :volunteer, path: "dla-wolontariusza"
            end
            resource :registration, only: [:new, :create, :destroy], path: "rejestracja", path_names: { new: "" }
            resource :registration_confirmation, only: [:show], path: "potwierdzenie-rejestracji"
          end

          resources :user_events, path: "moje-wydarzenia", only: [] do
            member do
              delete :resignation
            end
            collection do
              get :active, path: "aktywne"
              get :archived, path: "archiwalne"
              
              # Messages routes for user events
              get :messages, path: "wiadomosci", to: "user_messages#messages"
              get "messages/received", to: "user_messages#received", as: :messages_received
              get "messages/sent", to: "user_messages#sent", as: :messages_sent  
              get "messages/:id", to: "user_messages#show", as: :message
              get "messages/:id/reply", to: "user_messages#reply", as: :message_reply
              post "messages/:id/send_reply", to: "user_messages#send_reply", as: :send_message_reply
            end
          end
        end

        initializer "decidim_volunteering_events.initialize_routes" do
          Rails.application.routes.append do
            extend Decidim::Routes::LocaleRedirects
            scope "/:locale", **locale_scope_options do
              mount Decidim::Volunteering::Events::Engine, at: "/"
            end
          end
        end

        initializer "decidim_volunteering_events.register_resources" do
          Decidim.register_resource(:volunteering_event) do |resource|
            resource.model_class_name = "Decidim::Volunteering::Event"
            resource.card = "decidim/volunteering/events/event"
            resource.searchable = true
          end
        end

        initializer "decidim_volunteering_events.register_icons" do
          Decidim.icons.register(name: "price-tag-3-line", icon: "price-tag-3-line", category: "system", description: "", engine: :events)
        end

        initializer "decidim_volunteering_events.add_cells_view_paths" do
          Cell::ViewModel.view_paths << File.expand_path("#{Decidim::Volunteering::Events::Engine.root}/app/cells")
          Cell::ViewModel.view_paths << File.expand_path("#{Decidim::Volunteering::Events::Engine.root}/app/views") # for partials
        end
      end
    end
  end
end
