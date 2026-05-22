# frozen_string_literal: true

module Decidim
  module Volunteering
    module MultiFactorAuth
      # The controller to handle multi-factor authentication settings
      class MultiFactorAuthController < Decidim::ApplicationController
        include Decidim::UserProfile

        helper Decidim::VolunteeringPlat::TagsHelper

        before_action :ensure_eligible!, except: [:show]
        before_action :check_eligibility_for_show, only: [:show]

        def show
          enforce_permission_to(:read, :user, current_user:)
          @additional_data = current_user.additional_data
          @multi_factor_enabled = @additional_data&.mfa_enabled? || false
          @mfa_locked = @additional_data&.mfa_locked? || false
          @lockout_time_remaining = @additional_data&.mfa_lockout_time_remaining || 0
        end

        # Send test activation code
        def enable
          enforce_permission_to(:update, :user, current_user:)

          service = Decidim::Volunteering::MultiFactorAuthService.new(current_user.additional_data)
          result = service.send_activation_code

          if result.success?
            flash.now[:notice] = t("multi_factor_auth.enable.code_sent", scope: "decidim.volunteering", email: current_user.email)
            @code_sent = true
            @expires_at = result.expires_at
            @additional_data = current_user.additional_data
            @multi_factor_enabled = false
            render :show
          else
            flash.now[:alert] = t("multi_factor_auth.enable.#{result.error}", scope: "decidim.volunteering")
            @additional_data = current_user.additional_data
            @multi_factor_enabled = @additional_data&.mfa_enabled? || false
            render :show, status: :unprocessable_entity
          end
        end

        # Verify activation code and enable MFA
        def verify_enable
          enforce_permission_to(:update, :user, current_user:)

          code = params[:mfa_code]&.gsub(/\s|-/, '') # Remove spaces and dashes

          service = Decidim::Volunteering::MultiFactorAuthService.new(current_user.additional_data)
          result = service.enable_multi_factor(code)

          if result.success?
            flash[:success] = t("multi_factor_auth.verify_enable.success", scope: "decidim.volunteering")
            redirect_to decidim_volunteering_multi_factor_auth.multi_factor_auth_path
          else
            flash.now[:alert] = t("multi_factor_auth.verify_enable.#{result.error}",
                                  scope: "decidim.volunteering",
                                  attempts: result.attempts_remaining)
            @additional_data = current_user.additional_data
            @multi_factor_enabled = @additional_data&.mfa_enabled? || false
            @code_sent = true
            render :show, status: :unprocessable_entity
          end
        end

        # Disable MFA with password confirmation
        def disable
          enforce_permission_to(:update, :user, current_user:)

          password = params[:password]

          service = Decidim::Volunteering::MultiFactorAuthService.new(current_user.additional_data)
          result = service.disable_multi_factor(password, current_user)

          if result.success?
            flash[:success] = t("multi_factor_auth.disable.success", scope: "decidim.volunteering")
            redirect_to decidim_volunteering_multi_factor_auth.multi_factor_auth_path
          else
            flash.now[:alert] = t("multi_factor_auth.disable.#{result.error}", scope: "decidim.volunteering")
            @additional_data = current_user.additional_data
            @multi_factor_enabled = @additional_data&.mfa_enabled? || false
            render :show, status: :unprocessable_entity
          end
        end

        # Resend activation code
        def resend_code
          enforce_permission_to(:update, :user, current_user:)

          service = Decidim::Volunteering::MultiFactorAuthService.new(current_user.additional_data)
          result = service.resend_code(:activation)

          if result.success?
            flash.now[:notice] = t("multi_factor_auth.resend.success", scope: "decidim.volunteering")
            @code_sent = true
            @expires_at = result.expires_at
            @additional_data = current_user.additional_data
            @multi_factor_enabled = false
            render :show
          else
            flash.now[:alert] = t("multi_factor_auth.resend.#{result.error}", scope: "decidim.volunteering")
            @code_sent = true
            @additional_data = current_user.additional_data
            @multi_factor_enabled = @additional_data&.mfa_enabled? || false
            render :show, status: :unprocessable_entity
          end
        end

        private

        def ensure_eligible!
          return if current_user.eligible_for_multi_factor_auth?

          flash[:alert] = t("multi_factor_auth.not_eligible", scope: "decidim.volunteering")
          redirect_to decidim.account_path
        end

        def check_eligibility_for_show
          enforce_permission_to(:read, :user, current_user:)
          return if current_user.eligible_for_multi_factor_auth?

          flash[:alert] = t("multi_factor_auth.not_eligible", scope: "decidim.volunteering")
          redirect_to decidim.account_path
        end
      end
    end
  end
end
