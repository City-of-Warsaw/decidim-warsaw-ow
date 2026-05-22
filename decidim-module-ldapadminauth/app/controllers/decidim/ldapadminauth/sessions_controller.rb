module Decidim
  module Ldapadminauth
    class SessionsController < ApplicationController
      before_action :redirect_if_authenticated

      def new
        @form = AdloginForm.new
      end

      def create
        @form = AdloginForm.from_params(params)
        Decidim::Ldapadminauth::CreateAdminSession.call(@form) do
          on(:ok) do |user|
            sign_in(:user, user)

            flash[:notice] = I18n.t("decidim.components.ldapadminauth.form.success")
            redirect_to decidim.root_path
          end

          on(:invalid) do
            flash.now[:alert] = I18n.t("decidim.components.ldapadminauth.form.errors.invalidCredentials")
            render :new
          end

          on(:unavailable) do
            flash.now[:alert] = I18n.t("decidim.components.ldapadminauth.form.errors.serviceUnavailable")
            render :new
          end

          on(:blocked) do
            flash.now[:alert] = I18n.t("decidim.account.blocked")
            render :new
          end
        end
      end

      def redirect_if_authenticated
        redirect_to decidim.root_path if user_signed_in?
      end

    end
  end
end