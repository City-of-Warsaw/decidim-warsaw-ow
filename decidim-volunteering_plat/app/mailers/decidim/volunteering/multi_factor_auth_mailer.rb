# frozen_string_literal: true

module Decidim
  module Volunteering
    # Mailer for Multi-Factor Authentication codes and notifications
    class MultiFactorAuthMailer < ApplicationMailer
      helper Decidim::ResourceHelper

      # Send MFA code email (activation or login)
      def mfa_code_email
        @user = params[:user]
        @code = params[:code]
        @context = params[:context] # :activation or :login
        @validity_minutes = ENV.fetch("MFA_CODE_VALIDITY", "300").to_i / 60

        with_user(@user) do
          @organization = @user.organization
          subject = if @context == :activation
                      I18n.t("decidim.volunteering.mailers.multi_factor_auth.activation_code.subject")
                    else
                      I18n.t("decidim.volunteering.mailers.multi_factor_auth.login_code.subject")
                    end

          mail(to: @user.email, subject: subject)
        end
      end

      # Notify user that admin disabled their MFA
      def admin_disabled_notification
        @user = params[:user]

        with_user(@user) do
          @organization = @user.organization
          subject = I18n.t("decidim.volunteering.mailers.multi_factor_auth.admin_disabled.subject")

          mail(to: @user.email, subject: subject)
        end
      end
    end
  end
end
