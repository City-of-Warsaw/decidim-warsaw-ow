# frozen_string_literal: true

require "decidim/volunteering/offers/menu"

module Decidim
  module Volunteering
    module Offers
      # This is the engine that runs on the public interface of `Offers`.
      class AdminEngine < ::Rails::Engine
        isolate_namespace Decidim::Volunteering::Offers::Admin

        paths["db/migrate"] = nil
        paths["lib/tasks"] = nil

        # Add admin engine routes here
        routes do
          get "/answer_options", to: "registration_form#answer_options", as: :answer_options_volunteering_offer

          get "/offers/archived", to: "offers_archived#index", as: "archived_offers"
          get "/offers/archived/export", to: "offers_archived#export", as: "export_archived_offers"
          get "/offers/deleted", to: "offers_deleted#index", as: "deleted_offers"
          get "/offers/deleted/export", to: "offers_deleted#export", as: "export_deleted_offers"
          delete "/offers/deleted/:id", to: "offers_deleted#destroy", as: "destroy_deleted_offer"

          resources :offers, only: [:index, :new, :create, :edit, :update, :destroy] do
            collection do
              resources :categories
              get :export
              post :save_draft, to: "offers#save_draft"
            end
            resources :surveys do
              resource :copies, controller: "survey_copies", only: [:create]
              member do
                get "/answer/:session_token", to: "survey_answers#show", as: :show
                get "/answers", to: "survey_answers#index", as: :index
                get "/questions", to: "survey_questions#show", as: :show_questions
                put "/finish", to: "surveys#finish"
                put "/publish", to: "surveys#publish"
                post "/export_answers", to: "surveys#export_answers", as: :export_answers
                post "/answers/export_all", to: "survey_answers#export_all_answers", as: :export_all_answers
                post "/answer/:session_token/export", to: "survey_answers#export_single_answer", as: :export_single_answer
              end
            end
            resources :task_teams do
              member do
                post :send_message_to_selected
                post :send_message_to_all
                post :export_members
                delete "/remove_assignment/:member_id", to: "task_teams#remove_assignment", as: :remove_assignment
              end
            end
            member do
              put :archive, to: "offer_archive#archive"
              put :withdraw_verification, to: "offer_withdraw_verification#withdraw_verification"
              put :expire, to: "offer_expire#expire"
              get :details, to: "offer_verifications#show_details"
              delete :delete, to: "offer_delete#delete"
              delete :destroy_draft, to: "offers#destroy_draft"
              patch :revert_to_draft, to: "offers#revert_to_draft"
              get :clone, to: "offers#clone"
              post :clone, to: "offers#clone_offer"
              patch :clone, to: "offers#clone_offer"
              get :edit_published, to: "offers#edit_published"
              put :update_published, to: "offers#update_published"
              get :edit_expired, to: "offers#edit_expired"
              patch :update_expired, to: "offers#update_expired"
              put :update_expired, to: "offers#update_expired"
              patch :request_changes, to: "offers#request_changes"
              patch :update_draft, to: "offers#update_draft"
            end
            resources :group_applications, only: [:index, :show]
            resources :individual_applications do
              resource :send_message, controller: "application_send_message", only: [:update]
              member do
                patch :change_status
                post :assign_tag
                post :assign_position
                get :send_message_to_user
                get :volunteer_details, controller: "volunteer_details"
                post :create_volunteer_note, controller: "volunteer_details"
                patch :update_volunteer_note, controller: "volunteer_details"
                patch :update_volunteer_data, controller: "volunteer_details"
                post :export_volunteer_data, controller: "volunteer_details"
              end
              collection do
                post :bulk_change_status
                post :send_message_to_selected
                post :export_applications
                post :bulk_assign_tag
                post :bulk_assign_position
                delete :bulk_delete_tag
                delete :bulk_delete_position
              end
            end
            resources :accepted_volunteers do
              member do
                get :volunteer_details, controller: "volunteer_details"
                post :create_volunteer_note, controller: "volunteer_details"
                patch :update_volunteer_note, controller: "volunteer_details"
                patch :update_volunteer_data, controller: "volunteer_details"
                post :export_volunteer_data, controller: "volunteer_details"
              end
              collection do
                post :bulk_assign_tag
                post :bulk_assign_position
                delete :bulk_delete_tag, to: "accepted_volunteers#bulk_delete_tag"
                delete :bulk_delete_position, to: "accepted_volunteers#bulk_delete_position"
                post :bulk_create_work_cards
                post :bulk_delete_create_work_cards
                post :export_accepted_volunteers
                post :send_message_to_all
              end
            end
            resources :tags, only: [:index, :show, :new, :create, :edit, :update, :destroy] do
              member do
                delete "/remove_assignment/:application_id", to: "tags#remove_assignment", as: "remove_assignment"
                post :send_message_to_selected
                post :send_message_to_all
              end
            end
            resources :positions, only: [:index, :show, :new, :create, :edit, :update, :destroy] do
              member do
                delete "/remove_assignment/:application_id", to: "positions#remove_assignment", as: "remove_assignment"
                post :send_message_to_selected
                post :send_message_to_all
              end
            end
            resources :functionalities, only: [:index, :show, :new, :create, :edit, :update, :destroy]
            resources :offer_events, only: [:index, :show, :new, :create, :edit, :update, :destroy]
            resources :work_cards, only: [:index, :show, :new, :create, :edit, :update, :destroy] do
              member do
                delete :destroy_new
              end
            end
            resources :work_cards_bulk, only: [] do
              collection do
                get :edit, path: "edit/:work_card_ids", constraints: { work_card_ids: /[0-9,]+/ }
                patch :update, path: "update/:work_card_ids", constraints: { work_card_ids: /[0-9,]+/ }
              end
            end
            resources :work_cards_reports do
              collection do
                post :prepare
              end
            end
            resources :work_card_entries, only: [:index, :show, :new, :create, :edit, :update, :destroy] do
              collection do
                post :bulk_create
                delete :bulk_destroy
              end
            end
            resources :catalogs
            resources :files
            resource :target_group_recipients_preview, only: [:show], controller: "target_group_recipients_preview"
            resources :messages, only: [:index, :show, :new, :create] do
              member do
                get :reply
                post :reply, action: :send_reply
              end
              collection do
                get :sent
                get :received
                get :recipients_preview
                get :available_volunteers
              end
            end
            resources :offer_events, only: [:index, :show, :new, :create, :edit, :update, :destroy] do
              member do
                patch :close_registration
                get :registrations, to: "offer_event_registrations#index"
                post :export_registrations, to: "offer_event_registrations#export_registrations"
                post :send_message_to_selected, to: "offer_event_registrations#send_message_to_selected"
                post :send_message_to_all, to: "offer_event_registrations#send_message_to_all"
                post :send_message_to_all_registrations, to: "offer_events#send_message_to_all_registrations"
              end
              resources :blocks, controller: "offer_event_blocks", only: [] do
                member do
                  get :registrations, to: "offer_event_registrations#block_registrations"
                  post :export_block_registrations, to: "offer_event_registrations#export_block_registrations"
                  post :send_message_to_selected, to: "offer_event_registrations#send_message_to_selected_in_block"
                  post :send_message_to_all, to: "offer_event_registrations#send_message_to_all_in_block"
                end
              end
            end
            resources :users_search, only: [:index]
            # Mount document generator engine for individual offers
            mount Decidim::Volunteering::DocumentGenerator::AdminEngine, at: "/document_generator", as: "offer_document_generator"
          end

          resources :offer_verifications, only: [:index, :show] do
            get :changes
            get :compare_changes
            get :show_institution_data
            put :approve
            post :reject
            put :remove
          end
        end

        initializer "decidim_offers.admin_offers_menu" do
          Decidim.menu :admin_offers_menu do |menu|
            ::Decidim.permissions_registry.chain_for(::Decidim::Admin::ApplicationController) << ::Decidim::Volunteering::News::Permissions
            menu.add_item :active_offers,
                          I18n.t("menu.news.active", scope: "decidim.admin"),
                          decidim_admin_volunteering_offers.offers_path,
                          position: 10,
                          icon_name: "article-line",
                          active: is_active_link?(decidim_admin_volunteering_offers.offers_path, :exclusive)
            menu.add_item :archived_offers,
                          I18n.t("menu.news.archive", scope: "decidim.admin"),
                          decidim_admin_volunteering_offers.archived_offers_path,
                          position: 15,
                          icon_name: "archive-line",
                          active: is_active_link?(decidim_admin_volunteering_offers.archived_offers_path, :exclusive)
            menu.add_item :trash_offers,
                          I18n.t("menu.news.trash", scope: "decidim.admin"),
                          decidim_admin_volunteering_offers.deleted_offers_path,
                          position: 20,
                          icon_name: "delete-bin-line",
                          active: is_active_link?(decidim_admin_volunteering_offers.deleted_offers_path, :exclusive),
                          if: current_user.admin?
          end
        end

        initializer "decidim_offers.export_action_log" do
          config.to_prepare do
            Decidim::AdminLog::OrganizationPresenter.prepend(
              Decidim::Volunteering::Offers::AdminLog::OrganizationPresenterExtended
            )
          end
        end

        initializer "decidim_offers.admin_mount_routes" do
          Decidim::Admin::Engine.routes do
            Decidim::AdminDashboardRoutes.constrain(self) do
              mount Decidim::Volunteering::Offers::AdminEngine, at: "/volunteering", as: "decidim_admin_volunteering_offers"
            end
          end
        end

        initializer "decidim_offers.admin_menu" do
          Decidim::Volunteering::Offers::Menu.register_menu!
          Decidim::Volunteering::Offers::Menu.register_offer_menu!
        end

        def load_seed
          nil
        end
      end
    end
  end
end
