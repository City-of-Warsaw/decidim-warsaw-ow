# frozen_string_literal: true

require "rails"
require "decidim/core"

module Decidim
  module Volunteering
    module Registration
      # This is the engine that runs on the public interface of Offers.
      class Engine < ::Rails::Engine
        isolate_namespace Decidim::Volunteering::Registration

        routes do
          extend Decidim::Routes::LocaleRedirects
          scope "/:locale", **locale_scope_options do
            get "rejestracja", to: "registration_types#show", as: :registration_type_selection

            scope :registration do
              resource :volunteer, only: [:new, :create], path_names: { new: "" }
              resource :organization, only: [:new, :create], path_names: { new: "" } do
                resource :join, only: [:new, :create], path_names: { new: "" }
              end
              get "guardian_consent/:token", to: "guardian_consents#show", as: :guardian_consent
            end
          end
          scope :registration do
            post "gus_data/fetch", to: "gus_data#fetch", as: :gus_data_fetch
          end
        end

        initializer "decidim_registration.webpacker.assets_path" do
          Decidim.register_assets_path File.expand_path("app/packs", root)
        end

        initializer "decidim_registration.add_routes" do
          Rails.application.routes.append do
            mount Decidim::Volunteering::Registration::Engine, at: "/"
          end
        end

        initializer "decidim_registration.overrides", after: "decidim.action_controller" do
          config.to_prepare do
            Decidim::Devise::PasswordsController.include(Decidim::Volunteering::PasswordsController)
            Decidim::Devise::RegistrationsController.include(Decidim::Volunteering::Registration::SignUpRedirection)
          end
        end
      end
    end
  end
end
