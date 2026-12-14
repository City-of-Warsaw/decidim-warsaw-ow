# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      # This is the engine that runs on the admin interface of `DocumentGenerator`.
      class AdminEngine < ::Rails::Engine
        isolate_namespace Decidim::Volunteering::DocumentGenerator::Admin

        routes do
          resources :templates do
            member do
              get :preview
              get :duplicate
              get :preview_pdf
              post :preview_pdf
            end
            collection do
              get :generated_documents
              post :preview_pdf
            end
          end
          resources :generated_documents, only: [:index, :show, :destroy, :edit, :update] do
            member do
              patch :toggle_visibility
              get :download
            end
            collection do
              delete :bulk_destroy
              get :bulk_download
            end
          end
          resources :document_generation, only: [:new, :create] do
            collection do
              get :recipients_preview
            end
          end
          
          root to: "templates#index"
        end

        initializer "decidim_document_generator.admin_mount_routes" do
          Decidim::Admin::Engine.routes do
            Decidim::AdminDashboardRoutes.constrain(self) do
              mount Decidim::Volunteering::DocumentGenerator::AdminEngine, at: "/volunteering/document_generator", as: "decidim_admin_volunteering_document_generator"

              resources :document_templates do
                member do
                  get :preview
                  get :duplicate
                  get :preview_pdf
                  post :preview_pdf
                end
                collection do
                  post :preview_pdf
                end
              end
            end
          end
        end

        initializer "decidim_document_generator.admin_menu" do
          Decidim.menu :admin_menu do |menu|
            ::Decidim.permissions_registry.chain_for(::Decidim::Admin::ApplicationController) << ::Decidim::Volunteering::DocumentGenerator::Permissions
            menu.add_item :document_templates,
                          I18n.t("decidim.volunteering.document_generator.menu.admin_templates"),
                          "/admin/document_templates",
                          position: 11,
                          icon_name: "file-text-line",
                          if: current_user.admin?
          end
        end

        initializer "decidim_document_generator.register_icons" do
          Decidim.icons.register(name: "file-text-line", icon: "file-text-line", category: "system", description: "", engine: :core)
          Decidim.icons.register(name: "file-line", icon: "file-line", category: "system", description: "", engine: :core)
          Decidim.icons.register(name: "file-pdf-line", icon: "file-pdf-line", category: "system", description: "", engine: :core)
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
