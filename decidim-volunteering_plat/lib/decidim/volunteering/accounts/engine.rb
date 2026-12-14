# frozen_string_literal: true

require "rails"
require "decidim/core"

module Decidim
  module Volunteering
    module Accounts
      # This is the engine that runs on the public interface of Registration.
      class Engine < ::Rails::Engine
        isolate_namespace Decidim::Volunteering::Accounts

        routes do
          resources :user_applications, path: "moje-wolontariaty", only: [] do
            collection do
              get :individuals, path: "indywidualne"
              scope "indywidualne/:application_id", as: :individual do
                get "szczegoly", to: "user_applications#details", as: :details
                get "dostepne-wydarzenia", to: "user_applications#available_events", as: :available_events

                # Messages routes
                get "wiadomosci", to: "user_messages#messages", as: :messages
                get "wiadomosci/odebrane", to: "user_messages#received", as: :messages_received
                get "wiadomosci/wyslane", to: "user_messages#sent", as: :messages_sent
                get "wiadomosci/:id", to: "user_messages#show", as: :message
                get "wiadomosci/:id/odpowiedz", to: "user_messages#reply", as: :message_reply
                patch "wiadomosci/:id/wyslij-odpowiedz", to: "user_messages#send_reply", as: :message_send_reply

                resources :positions, only: [:index], path: "stanowiska", controller: "positions"
                resources :documents, path: "dokumenty", controller: "documents" do
                  member do
                    get :download
                    get :download_file, path: "plik"
                    get :download_work_card, path: "karta-pracy"
                  end
                end
                resource :user_calendar, only: [:show], path: "twoj-kalendarz", controller: "user_calendar" do
                  resources :past_events, only: [:show, :index], path: "minione-wydarzenia", controller: "user_calendar_past_events"
                  member do
                    get "/wydarzenie/:id", to: "user_calendar#show_event_detail", as: :event_detail
                    patch "/wydarzenie/:id/withdraw", to: "user_calendar#withdraw", as: :withdraw_event
                  end
                end
                get "stanowiska", to: "user_applications#positions", as: :positions
                patch "rezygnacja", to: "user_applications#resign", as: :resign
                resources :event_registrations, only: [:destroy], param: :block_id do
                  member do
                    post :create
                    patch :withdraw
                  end
                end

                # Event details and registration routes
                get "wydarzenie/:event_id", to: "event_details#show", as: :event_details
                resources :task_teams,
                          only: [:index, :show],
                          path: "zespoly-zadaniowe",
                          controller: "task_teams" do
                  member do
                    get :show_leader_confirmation, path: "potwierdzenie-lidera"
                    put :confirm_leader

                    # Task team messaging routes
                    get "wyslij-wiadomosc", to: "user_messages#new_task_team_message", as: :new_message
                    post "wyslij-wiadomosc", to: "user_messages#send_task_team_message", as: :send_message
                    get "napisz-do-lidera", to: "user_messages#message_task_team_leader", as: :message_leader
                  end
                end
                resources :surveys, only: [:index, :show, :update], path: "ankiety", controller: "surveys"
              end
              get :groups, path: "grupowe"
              get "grupowe/:application_id", to: "user_applications#show", as: :group
              scope "grupowe/:application_id", as: :group do
                get "szczegoly", to: "user_applications#details", as: :details
              end
            end
            resource :organizer_praise, path: "pochwal-organizatora", only: [:create, :destroy]
          end
        end

        initializer "decidim_accounts.webpacker.assets_path" do
          Decidim.register_assets_path File.expand_path("app/packs", root)
        end

        initializer "decidim_accounts.add_routes" do
          Rails.application.routes.append do
            extend Decidim::Routes::LocaleRedirects
            scope "/:locale", **locale_scope_options do
              mount Decidim::Volunteering::Accounts::Engine, at: "/"
            end
          end
        end

        initializer "decidim_accounts.overrides", after: "decidim.action_controller" do
          config.to_prepare do
            Decidim::AccountForm.include(Decidim::Volunteering::Accounts::AccountExtendedForm)
            Decidim::DestroyAccount.include(Decidim::Volunteering::Accounts::DestroyAccount)
            Decidim::UpdateAccount.include(Decidim::Volunteering::Accounts::UpdateAccount)
          end
        end
      end
    end
  end
end
