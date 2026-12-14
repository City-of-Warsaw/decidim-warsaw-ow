# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class AdminEngine < ::Rails::Engine
        isolate_namespace Decidim::Volunteering::Events::Admin

        routes do
          scope :events do
            resources :archived, controller: "events_archived", as: "archived_events", only: [:index]
            get ':id/participants', to: 'events#participants', as: 'event_participants'
            get ':id/participants/:participant_id/details', to: 'event_participant_details#show', as: 'event_participant_details'
            post ':id/send_message_to_selected', to: 'events#send_message_to_selected', as: 'send_message_to_selected_event_participants'
            post ':id/send_message_to_user', to: 'events#send_message_to_user', as: 'send_message_to_event_user'
            post ':id/export_participants', to: 'events#export_participants', as: 'export_event_participants'
          end
          
          # Global messages routes for all events
          resources :messages, only: [:index, :show, :new, :create] do
            get :received, on: :collection
            get :sent, on: :collection
            get :reply, on: :member
            post :send_reply, on: :member
          end
          
          resources :events do
            resource :duplicate, controller: "event_duplicate", only: [:new, :create]
            resource :cancel, controller: "event_cancel", only: [:update]
            
            # Messages routes for specific event
            resources :messages, only: [:index, :show, :new, :create], as: :event_messages do
              get :received, on: :collection
              get :sent, on: :collection
              get :reply, on: :member
              post :send_reply, on: :member
            end
          end
          root to: "events#index"
        end

        initializer "decidim_events.admin_mount_routes" do
          Decidim::Admin::Engine.routes do
            Decidim::AdminDashboardRoutes.constrain(self) do
              mount Decidim::Volunteering::Events::AdminEngine, at: "/volunteering", as: "decidim_admin_volunteering_events"
            end
          end
        end

        initializer "decidim_events.admin_menu" do
          Decidim.menu :admin_menu_modules do |menu|
            ::Decidim.permissions_registry.chain_for(::Decidim::Admin::ApplicationController) << ::Decidim::Volunteering::Events::Permissions
            menu.add_item :events,
                          I18n.t("menu.events.events", scope: "decidim.admin"),
                          decidim_admin_volunteering_events.events_path,
                          ow_icon_name: "menu-events",
                          position: 20,
                          active: is_active_link?(decidim_admin_volunteering_events.events_path),
                          if: Decidim::Volunteering::Events::Admin::Permissions.admin_menu_entry_allowed?(current_user)
          end

          Decidim.menu :admin_events_menu do |menu|
            ::Decidim.permissions_registry.chain_for(::Decidim::Admin::ApplicationController) << ::Decidim::Volunteering::Events::Permissions

            menu.add_item :active_events,
                          I18n.t("active", scope: "decidim.admin.menu.events"),
                          decidim_admin_volunteering_events.events_path,
                          position: 1,
                          active: is_active_link?(decidim_admin_volunteering_events.events_path, :exclusive),
                          if: Decidim::Volunteering::Events::Admin::Permissions.admin_menu_entry_allowed?(current_user)
            menu.add_item :archived_events,
                          I18n.t("archived", scope: "decidim.admin.menu.events"),
                          decidim_admin_volunteering_events.archived_events_path,
                          position: 2,
                          active: is_active_link?(decidim_admin_volunteering_events.archived_events_path),
                          if: Decidim::Volunteering::Events::Admin::Permissions.admin_menu_entry_allowed?(current_user)
            menu.add_item :messages,
                          I18n.t("messages", scope: "decidim.admin.menu.events"),
                          decidim_admin_volunteering_events.messages_path,
                          position: 3,
                          active: is_active_link?(decidim_admin_volunteering_events.messages_path),
                          if: Decidim::Volunteering::Events::Admin::Permissions.admin_menu_entry_allowed?(current_user)
          end
        end

        initializer "decidim_volunteering_admin_events.register_icons" do
          Decidim.icons.register(name: "clipboard-line", icon: "clipboard-line", category: "system", description: "", engine: :core)
        end

        def load_seed
          nil
        end


        paths["db/migrate"] = nil
        paths["lib/tasks"] = nil

      end
    end
  end
end
