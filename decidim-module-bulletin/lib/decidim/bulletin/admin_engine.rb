# frozen_string_literal: true

require_relative "menu"
module Decidim
  module Bulletin
    class AdminEngine < ::Rails::Engine
      isolate_namespace Decidim::Bulletin::Admin
      paths["db/migrate"] = nil
      paths["lib/tasks"] = nil
      routes do
        resources :bulletin_email_servers, path: "email_servers", controller: "email_servers"
        resources :bulletin_lists, path: "lists", controller: "lists" do
          resources :subscriptions, controller: "list_subscriptions" do
            collection do
              get :export_csv
              get :export_xlsx
            end
          end
        end
        resources :email_templates, path: "templates", controller: "email_templates"
        resources :campaigns, path: "campaigns", controller: "campaigns" do
          collection do
            get "new_from_template/:id", action: :new_from_template, as: :new_from_template
            post "create_draft", action: :create_draft, as: :create_draft
            post "send_test_email_on_create", action: :send_test_email, as: :send_test_email
            put ":id/update_draft", action: :update_draft, as: :update_draft
            post ":id/send_test_email_on_update", action: :send_test_email, as: :send_test_email_on_update
          end
        end
        root to: "campaigns#index"
      end

      initializer "decidim_bulletin.admin_mount_routes" do
        Decidim::Admin::Engine.routes do
          Decidim::AdminDashboardRoutes.constrain(self) do
            mount Decidim::Bulletin::AdminEngine, at: "/bulletin", as: "decidim_admin_bulletin"
          end
        end
      end

      initializer "decidim_bulletin.register_icons" do
        Decidim.icons.register(name: "email", icon: "email", category: "system", description: "Email icon", engine: :admin)
      end

      initializer "decidim_bulletin.admin_menu" do
        Decidim.menu :admin_menu do |menu|
          menu.add_item :newsletter,
                        I18n.t("bulletin.menu.title", scope: "decidim.admin"),
                        decidim_admin_bulletin.campaigns_path,
                        icon_name: "mail-add-line",
                        position: 30,
                        active: is_active_link?(decidim_admin_bulletin.campaigns_path, :inclusive) ||
                                is_active_link?(decidim_admin_bulletin.bulletin_lists_path, :inclusive) ||
                                is_active_link?(decidim_admin_bulletin.email_templates_path, :inclusive) ||
                                is_active_link?(decidim_admin_bulletin.bulletin_email_servers_path, :inclusive),
                        if: current_user.admin?
        end
        Decidim::Bulletin::Menu.register_newsletter_menu!
      end
    end
  end
end
