# frozen_string_literal: true

module Decidim
  module Volunteering
    # Service class for handling Multi-Factor Authentication operations
    class MultiFactorAuthService
      attr_reader :additional_data

      def initialize(additional_data)
        @additional_data = additional_data
      end

      # Generate and send MFA code for activation
      def send_activation_code
        return failure(:not_eligible) unless additional_data&.eligible_for_multi_factor_auth?
        return failure(:locked) if additional_data.mfa_locked?

        code = additional_data.generate_mfa_code!
        send_mfa_email(:activation, code)

        success(code: code, expires_at: additional_data.mfa_sent_at + validity_period.seconds)
      end

      # Generate and send MFA code for login verification
      def send_login_code
        return failure(:not_enabled) unless additional_data&.mfa_enabled?
        return failure(:locked) if additional_data.mfa_locked?

        code = additional_data.generate_mfa_code!
        send_mfa_email(:login, code)

        success(code: code, expires_at: additional_data.mfa_sent_at + validity_period.seconds)
      end

      # Resend MFA code (with cooldown check)
      def resend_code(context = :login)
        return failure(:locked) if additional_data.mfa_locked?
        return failure(:cooldown) if within_resend_cooldown?

        code = additional_data.generate_mfa_code!
        send_mfa_email(context, code)

        success(code: code, expires_at: additional_data.mfa_sent_at + validity_period.seconds)
      end

      # Validate MFA code
      def validate_code(code)
        if additional_data.mfa_locked?
          log_failure(:locked_attempt, locked_until: additional_data.mfa_locked_until)
          return failure(:locked, attempts_remaining: 0)
        end

        return failure(:expired) unless additional_data.mfa_valid?
        return failure(:blank) if code.blank?

        if additional_data.verify_mfa_code(code)
          log_success(:verification_success)
          success(verified: true)
        else
          # Reload to get updated failed_attempts count after increment
          additional_data.reload
          remaining = max_attempts - additional_data.mfa_failed_attempts
          log_failure(:verification_failed, attempts: additional_data.mfa_failed_attempts, remaining: remaining)
          failure(:invalid_code, attempts_remaining: remaining)
        end
      end

      # Enable MFA for user (after successful test code verification)
      # Note: Uses verify_mfa_code_without_lockout to avoid blocking user during activation
      def enable_multi_factor(code)
        return failure(:not_eligible) unless additional_data&.eligible_for_multi_factor_auth?
        return failure(:already_enabled) if additional_data.mfa_enabled?
        return failure(:expired) unless additional_data.mfa_valid?
        return failure(:blank) if code.blank?

        if additional_data.verify_mfa_code_without_lockout(code)
          additional_data.enable_multi_factor_auth!
          log_success(:multi_factor_enabled)
          success(enabled: true)
        else
          failure(:invalid_code)
        end
      end

      # Disable MFA (requires password confirmation)
      def disable_multi_factor(password, user)
        return failure(:not_enabled) unless additional_data&.mfa_enabled?
        return failure(:invalid_password) unless user.valid_password?(password)

        additional_data.disable_multi_factor_auth!
        log_success(:multi_factor_disabled)
        success(disabled: true)
      end

      # Admin force disable (no password required, logs admin action)
      def admin_force_disable(admin_user)
        return failure(:not_enabled) unless additional_data&.mfa_enabled?

        additional_data.disable_multi_factor_auth!
        log_admin_action(admin_user, :admin_force_disable)
        notify_user_of_admin_disable
        success(disabled: true)
      end

      private

      def send_mfa_email(context, code)
        user = additional_data.user
        Decidim::Volunteering::MultiFactorAuthMailer.with(user: user, code: code, context: context)
                                                    .mfa_code_email
                                                    .deliver_later(priority: 0) # Highest priority for MFA emails
      end

      def notify_user_of_admin_disable
        user = additional_data.user
        Decidim::Volunteering::MultiFactorAuthMailer.with(user: user)
                                                    .admin_disabled_notification
                                                    .deliver_later
      end

      def within_resend_cooldown?
        return false if additional_data.mfa_sent_at.blank?

        cooldown = ENV.fetch("MFA_RESEND_COOLDOWN", "60").to_i
        additional_data.mfa_sent_at > (Time.current - cooldown.seconds)
      end

      def validity_period
        ENV.fetch("MFA_CODE_VALIDITY", "300").to_i
      end

      def max_attempts
        ENV.fetch("MFA_MAX_ATTEMPTS", "3").to_i
      end

      def success(data = {})
        OpenStruct.new(success?: true, **data)
      end

      def failure(reason, data = {})
        OpenStruct.new(success?: false, error: reason, **data)
      end

      def log_success(action)
        user = additional_data.user
        Decidim.traceability.perform_action!(
          action,
          user,
          user,
          extra: {
            ip_address: request_ip,
            user_agent: request_user_agent
          }
        )
      rescue StandardError => e
        Rails.logger.error("Failed to log MFA action: #{e.message}")
      end

      def log_failure(action, details = {})
        user = additional_data.user
        Decidim.traceability.perform_action!(
          action,
          user,
          user,
          extra: {
            ip_address: request_ip,
            user_agent: request_user_agent,
            **details
          }
        )
      rescue StandardError => e
        Rails.logger.error("Failed to log MFA failure: #{e.message}")
      end

      def log_admin_action(admin_user, action)
        user = additional_data.user
        Decidim.traceability.perform_action!(
          action,
          admin_user,
          user,
          extra: {
            ip_address: request_ip,
            user_agent: request_user_agent,
            admin_id: admin_user.id,
            admin_email: admin_user.email
          }
        )
      rescue StandardError => e
        Rails.logger.error("Failed to log admin MFA action: #{e.message}")
      end

      def request_ip
        RequestStore.store[:current_ip] || "unknown"
      end

      def request_user_agent
        # SECURITY: User-Agent is only used for audit logging, never in SQL queries.
        # We sanitize it anyway as defense-in-depth to prevent false positives
        # in security scans and ensure log integrity.
        raw_agent = RequestStore.store[:current_user_agent] || "unknown"
        sanitize_user_agent(raw_agent)
      end

      def sanitize_user_agent(user_agent)
        return "unknown" if user_agent.blank?
        
        # Remove potentially dangerous characters that could cause issues in logs
        # or be flagged by security scanners (quotes, SQL keywords, control chars)
        sanitized = user_agent.to_s.strip
                              .gsub(/[\x00-\x1F\x7F]/, '') # Remove control characters
                              .gsub(/['";]/, '')            # Remove quotes and semicolons
        
        # Truncate to 200 characters manually
        sanitized = sanitized[0...200] if sanitized.length > 200
        
        sanitized.presence || "unknown"
      end
    end
  end
end
