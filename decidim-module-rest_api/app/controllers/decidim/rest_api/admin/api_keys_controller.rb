# frozen_string_literal: true

module Decidim
  module RestApi
    module Admin
      class ApiKeysController < ApplicationController

        before_action :check_permissions

        include Paginable

        helper_method :api_keys

        def new
          @form = form(RestApi::Admin::ApiKeyForm).instance
        end

        def edit
          @form = form(RestApi::Admin::ApiKeyForm).from_model(api_key)
        end

        def create
          @form = form(RestApi::Admin::ApiKeyForm).from_params(params)

          ApiKeys::CreateApiKey.call(@form) do
            on(:ok) do
              flash[:notice] = t("decidim.rest_api.admin.api_keys.create.success")

              redirect_to api_keys_path
            end

            on(:invalid) do
              flash.now[:alert] = t("decidim.rest_api.admin.api_keys.create.error")
              render :new
            end
          end
        end

        def update
          @form = form(RestApi::Admin::ApiKeyForm).from_params(params)

          ApiKeys::UpdateApiKey.call(@form, api_key) do
            on(:ok) do
              flash[:notice] = t("decidim.rest_api.admin.api_keys.update.success")

              redirect_to api_keys_path
            end

            on(:invalid) do
              flash.now[:alert] = t("decidim.rest_api.admin.api_keys.update.error")
              render :edit
            end
          end
        end

        def destroy
          @api_key = ApiKey.find(params[:id])

          ApiKeys::DeleteApiKey.call(@api_key) do
            on(:ok) do
              flash[:notice] = t("decidim.rest_api.admin.api_keys.destroy.success")

              redirect_to api_keys_path
            end
          end
        end

        def api_key
          @api_key ||= ApiKey.find(params[:id])
        end

        def api_keys
          @api_keys ||= paginate(collection)
        end

        def collection
          ApiKey.order(:issued_to)
        end

        def check_permissions
          enforce_permission_to(:manage, :rest_api)
        end
      end
    end
  end
end
