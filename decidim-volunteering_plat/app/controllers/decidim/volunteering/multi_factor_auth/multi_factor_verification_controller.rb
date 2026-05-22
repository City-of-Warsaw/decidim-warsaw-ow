# frozen_string_literal: true

module Decidim
  module Volunteering
    module MultiFactorAuth
      # Controller for handling multi-factor verification during login
      class MultiFactorVerificationController < Decidim::ApplicationController
        skip_before_action :verify_authenticity_token, only: [:create]
        skip_before_action :store_current_location
        skip_before_action :ensure_mfa_verification

        helper Decidim::VolunteeringPlat::TagsHelper

        layout "decidim/application"

        def new

          # If user is somehow logged in before MFA verification, log them out
          if user_signed_in?
            sign_out(current_user)
            session.delete(:pending_mfa_user_id)
            flash[:alert] = t("multi_factor_verification.session_invalidated", scope: "decidim.volunteering")
            redirect_to decidim.new_user_session_path and return
          end

          @pending_user_id = session[:pending_mfa_user_id]

          unless @pending_user_id
            flash[:alert] = t("multi_factor_verification.no_pending_session", scope: "decidim.volunteering")
            redirect_to decidim.new_user_session_path and return
          end

          @user = Decidim::User.find_by(id: @pending_user_id)

          unless @user&.additional_data&.mfa_enabled?
            session.delete(:pending_mfa_user_id)
            flash[:alert] = t("multi_factor_verification.not_enabled", scope: "decidim.volunteering")
            redirect_to decidim.new_user_session_path and return
          end

          # Send MFA code if not already sent or expired
          if @user.additional_data.mfa_sent_at.blank? || !@user.additional_data.mfa_valid?
            service = Decidim::Volunteering::MultiFactorAuthService.new(@user.additional_data)
            result = service.send_login_code

            unless result.success?
              flash[:alert] = t("multi_factor_verification.send_failed", scope: "decidim.volunteering")
            end
          end

          @mfa_locked = @user.additional_data.mfa_locked?
          @lockout_time_remaining = @user.additional_data.mfa_lockout_time_remaining
          @time_remaining = @user.additional_data.mfa_time_remaining
        end

        def create
          # If user is somehow already signed in, sign them out
          if user_signed_in?
            sign_out(current_user)
            session.delete(:pending_mfa_user_id)
            flash[:alert] = t("multi_factor_verification.session_invalidated", scope: "decidim.volunteering")
            redirect_to decidim.new_user_session_path and return
          end

          @pending_user_id = session[:pending_mfa_user_id]

          unless @pending_user_id
            flash[:alert] = t("multi_factor_verification.no_pending_session", scope: "decidim.volunteering")
            redirect_to decidim.new_user_session_path and return
          end

          @user = Decidim::User.find_by(id: @pending_user_id)

          unless @user&.additional_data&.mfa_enabled?
            session.delete(:pending_mfa_user_id)
            flash[:alert] = t("multi_factor_verification.not_enabled", scope: "decidim.volunteering")
            redirect_to decidim.new_user_session_path and return
          end

          code = params[:mfa_code]&.gsub(/\s|-/, '') # Remove spaces and dashes

          service = Decidim::Volunteering::MultiFactorAuthService.new(@user.additional_data)
          result = service.validate_code(code)

          if result.success?
            # Clear pending MFA session
            session.delete(:pending_mfa_user_id)

            # Sign in user
            sign_in(@user, scope: :user)

            flash[:success] = t("multi_factor_verification.success", scope: "decidim.volunteering")
            redirect_to decidim.root_path
          else
            # Reload to get updated mfa_locked status after validation
            @user.additional_data.reload
            @mfa_locked = @user.additional_data.mfa_locked?
            @lockout_time_remaining = @user.additional_data.mfa_lockout_time_remaining
            @time_remaining = @user.additional_data.mfa_time_remaining

            # If user is now locked, clear session and redirect to login
            if @mfa_locked || result.error == :locked
              session.delete(:pending_mfa_user_id)

              # Make sure user is logged out
              sign_out(@user) if user_signed_in?

              flash[:alert] = t("multi_factor_verification.locked",
                                scope: "decidim.volunteering",
                                minutes: (@lockout_time_remaining / 60.0).ceil)
              redirect_to decidim.new_user_session_path and return
            end

            flash.now[:alert] = t("multi_factor_verification.#{result.error}",
                                  scope: "decidim.volunteering",
                                  attempts: result.attempts_remaining)

            render :new, status: :unprocessable_entity
          end
        end

        def resend
          @pending_user_id = session[:pending_mfa_user_id]

          unless @pending_user_id
            flash[:alert] = t("multi_factor_verification.no_pending_session", scope: "decidim.volunteering")
            redirect_to decidim.new_user_session_path and return
          end

          @user = Decidim::User.find_by(id: @pending_user_id)

          service = Decidim::Volunteering::MultiFactorAuthService.new(@user.additional_data)
          result = service.resend_code(:login)

          if result.success?
            flash.now[:notice] = t("multi_factor_verification.resend_success", scope: "decidim.volunteering")
          else
            flash.now[:alert] = t("multi_factor_verification.resend_#{result.error}", scope: "decidim.volunteering")
          end

          @mfa_locked = @user.additional_data.mfa_locked?
          @lockout_time_remaining = @user.additional_data.mfa_lockout_time_remaining
          @time_remaining = @user.additional_data.mfa_time_remaining

          render :new
        end

        def cancel
          # Clear pending MFA session
          session.delete(:pending_mfa_user_id)

          # Redirect to login page
          redirect_to decidim.new_user_session_path
        end
      end
    end
  end
end
