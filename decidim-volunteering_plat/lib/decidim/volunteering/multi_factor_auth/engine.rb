# frozen_string_literal: true

require "rails"
require "decidim/core"

module Decidim
  module Volunteering
    module MultiFactorAuth
      # This is the engine that handles multi-factor authentication functionality
      class Engine < ::Rails::Engine
        isolate_namespace Decidim::Volunteering::MultiFactorAuth

        routes do
          resource :multi_factor_auth, only: [:show], path: "account_security", controller: "multi_factor_auth" do
            post :enable, on: :collection
            post :verify_enable, on: :collection
            post :disable, on: :collection
            post :resend_code, on: :collection
          end

          resource :multi_factor_verification, only: [:new, :create], path: "weryfikacja-dwustopniowa", controller: "multi_factor_verification" do
            post :resend, on: :collection
            get :cancel, on: :collection
          end

          # MFA Promotion popup actions
          post "multi_factor_promotion/remind_later", to: "multi_factor_promotion#remind_later", as: "multi_factor_promotion_remind_later"
          post "multi_factor_promotion/dismiss", to: "multi_factor_promotion#dismiss", as: "multi_factor_promotion_dismiss"
        end

        initializer "decidim_volunteering_multi_factor_auth.append_routes", after: :load_config_initializers do
          Rails.application.routes.prepend do
            mount Decidim::Volunteering::MultiFactorAuth::Engine => "/"
          end
        end
      end
    end
  end
end
