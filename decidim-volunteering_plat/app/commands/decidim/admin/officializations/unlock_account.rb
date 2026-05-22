# frozen_string_literal: true

module Decidim
  module Admin
    module Officializations
      # Command to unlock a user account that has been locked due to
      # failed login attempts (Devise lockable) and/or failed MFA attempts.
      class UnlockAccount < Decidim::Command
        def initialize(user, current_user)
          @user = user
          @current_user = current_user
        end

        def call
          return broadcast(:invalid) if @user.blank?

          transaction do
            unlock_devise_lockable
            unlock_mfa_lockout
            log_admin_action
          end

          broadcast(:ok)
        rescue ActiveRecord::RecordInvalid
          broadcast(:invalid)
        end

        private

        def unlock_devise_lockable
          return unless @user.access_locked?

          @user.update!(
            locked_at: nil,
            failed_attempts: 0
          )
        end

        def unlock_mfa_lockout
          return unless @user.additional_data&.mfa_locked?

          @user.additional_data.reset_mfa_attempts!
        end

        def log_admin_action
          Decidim.traceability.perform_action!(
            "unlock",
            @user,
            @current_user,
            {
              resource_title: user_display_name,
              email: @user.email,
              user_id: @user.id
            }
          )
        end

        def user_display_name
          if @user.additional_data.present?
            "#{@user.additional_data.first_name} #{@user.additional_data.last_name}".strip.presence || @user.email
          else
            @user.email
          end
        end
      end
    end
  end
end
