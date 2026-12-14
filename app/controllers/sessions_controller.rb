class SessionsController < Decidim::Devise::SessionsController
  # Prevent Devise from automatically logging in user before we check MFA
  prepend_before_action :check_mfa_before_auth, only: [:create]

  def create

    # Clear any pending MFA session data before logging in
    # This prevents old session data from interfering with successful login
    session.delete(:pending_mfa_user_id)

    super do |user|
      if user.admin?
        # Check that the admin password passes the validation and clear the
        # `password_updated_at` field when the password is weak to force a
        # password update on the user.
        #
        # Handles a case when the user registers through the registration
        # form and they are promoted to an admin after that. In this case,
        # the newly promoted admin user would otherwise have to change their
        # password straight away even if they originally registered with a
        # strong password.
        validator = PasswordValidator.new({ attributes: :password })
        user.update!(password_updated_at: nil) unless validator.validate_each(user, :password, sign_in_params[:password])
      end
    end

    # Handle failed authentication with lockable warnings
    if response.redirect? && flash[:alert] && sign_in_params[:email].present?
      handle_failed_authentication_warnings
    end
  end

  # Override destroy to clear stored locations that might redirect to /cable
  def destroy
    # Clear pending MFA session
    session.delete(:pending_mfa_user_id)

    # Clear all return_to keys to prevent redirect to /cable
    session.keys.grep(/return_to/).each { |key| session.delete(key) }

    # Clear Devise's stored location
    store_location_for(:user, nil)

    super
  end

  # Override Devise's after_sign_out_path_for to always go to root
  # This prevents redirect to /cable or other stored locations
  def after_sign_out_path_for(resource_or_scope)
    decidim.root_path
  end

  # Chrome requests this URL on its own. If it was stored as the page to
  # return to, send the user to the homepage instead.
  def after_sign_in_path_for(resource)
    path = super
    return decidim.root_path if browser_probe_path?(path)

    path
  end

  def browser_probe_path?(path)
    URI.parse(path.to_s).path.to_s.start_with?("/.well-known/")
  rescue URI::InvalidURIError
    false
  end

  protected

  # Check MFA requirement BEFORE Devise processes authentication
  def check_mfa_before_auth
    return unless request.post? && sign_in_params[:email].present? && sign_in_params[:password].present?

    # Find user by email
    user = Decidim::User.find_by(email: sign_in_params[:email], organization: current_organization)
    return unless user

    # Use user's saved locale preference, fall back to session locale or current_locale
    user_locale = user.locale.presence || session[:user_locale] || current_locale

    # Check if user account has been deleted
    if user.deleted?
      # Do not reveal that account existed - let Devise handle with generic invalid message
      return
    end

    # Check if user is administratively blocked (by admin)
    if user.blocked?
      flash[:alert] = I18n.t("decidim.account.blocked", locale: user_locale)
      redirect_to new_user_session_path(locale: user_locale) and return
    end

    # Check if user is locked due to failed login attempts (Devise lockable)
    if user.access_locked?
      # Calculate remaining time until unlock
      if user.locked_at && Devise.unlock_in
        unlock_time = user.locked_at + Devise.unlock_in
        remaining_minutes = ((unlock_time - Time.current) / 1.minute).ceil

        if remaining_minutes > 0
          flash[:alert] = I18n.t("devise.failure.locked_with_time", time: remaining_minutes, locale: user_locale)
        else
          # Lock time has passed, let Devise handle unlock
          return
        end
      else
        flash[:alert] = I18n.t("devise.failure.locked", locale: user_locale)
      end
      redirect_to new_user_session_path(locale: user_locale) and return
    end

    # Check for migrated user with incorrect password BEFORE validating password
    # This ensures the migration message is shown instead of generic invalid password message
    if user.additional_data&.migrated? && !user.valid_password?(sign_in_params[:password])
      user_locale = user.locale.presence || session[:user_locale] || current_locale
      flash[:alert] = I18n.t("devise.failure.migrated_password_change_required", locale: user_locale)
      redirect_to new_user_session_path(locale: user_locale) and return
    end

    # Verify password is correct for non-migrated users
    return unless user.valid_password?(sign_in_params[:password])

    # Check if user is active for authentication (includes guardian consent check for minors)
    unless user.active_for_authentication?
      flash[:alert] = I18n.t("devise.failure.#{user.inactive_message}", locale: user_locale)
      redirect_to new_user_session_path(locale: user_locale) and return
    end

    # Check if user requires MFA verification
    mfa_enabled = user.additional_data&.mfa_enabled? == true

    if mfa_enabled && !user.admin? && !user.managed?

      # Check if MFA is locked before sending code
      if user.additional_data.mfa_locked?
        session[:pending_mfa_user_id] = user.id
        # Use user's saved locale preference, fall back to session locale or current_locale
        mfa_locale = user.locale.presence || session[:user_locale] || current_locale
        flash[:alert] = I18n.t("multi_factor_verification.locked_message",
                               scope: "decidim.volunteering",
                               locale: mfa_locale,
                               minutes: (user.additional_data.mfa_lockout_time_remaining / 60.0).ceil)
        redirect_to decidim_volunteering_multi_factor_auth.new_multi_factor_verification_path(locale: mfa_locale) and return
      end

      # Generate and send new verification code
      service = Decidim::Volunteering::MultiFactorAuthService.new(user.additional_data)
      result = service.send_login_code

      # Store user ID in session for MFA verification
      session[:pending_mfa_user_id] = user.id

      # Use user's saved locale preference, fall back to session locale or current_locale
      mfa_locale = user.locale.presence || session[:user_locale] || current_locale

      # Set flash message based on result (using user's locale)
      if result.success?
        flash[:notice] = I18n.t("multi_factor_verification.code_sent", scope: "decidim.volunteering", locale: mfa_locale)
      else
        flash[:alert] = I18n.t("multi_factor_verification.send_failed", scope: "decidim.volunteering", locale: mfa_locale)
      end

      # Redirect to MFA verification WITHOUT logging in
      redirect_to decidim_volunteering_multi_factor_auth.new_multi_factor_verification_path(locale: mfa_locale) and return
    end
  end

  def check_locked_user
    return false unless sign_in_params[:email].present?

    # Find user by email
    user = Decidim::User.find_by(email: sign_in_params[:email], organization: current_organization)
    return false unless user

    # Check if account is already locked
    if user.access_locked?
      # Use user's saved locale preference, fall back to session locale or current_locale
      user_locale = user.locale.presence || session[:user_locale] || current_locale

      # Calculate remaining time until unlock
      if user.locked_at && Devise.unlock_in
        unlock_time = user.locked_at + Devise.unlock_in
        remaining_minutes = ((unlock_time - Time.current) / 1.minute).ceil

        if remaining_minutes > 0
          flash[:alert] = I18n.t("devise.failure.locked_with_time", time: remaining_minutes, locale: user_locale)
        else
          flash[:alert] = I18n.t("devise.failure.locked", locale: user_locale)
        end
      else
        flash[:alert] = I18n.t("devise.failure.locked", locale: user_locale)
      end

      redirect_to new_user_session_path(locale: user_locale)
      return true
    end

    false
  end

  def handle_failed_authentication_warnings
    user = Decidim::User.find_by(email: sign_in_params[:email], organization: current_organization)
    return unless user

    # Reload user to get updated failed_attempts count
    user.reload

    # Use user's saved locale preference, fall back to session locale or current_locale
    user_locale = user.locale.presence || session[:user_locale] || current_locale

    if user.access_locked?
      # Calculate remaining time until unlock
      if user.locked_at && Devise.unlock_in
        unlock_time = user.locked_at + Devise.unlock_in
        remaining_minutes = ((unlock_time - Time.current) / 1.minute).ceil

        if remaining_minutes > 0
          flash[:alert] = I18n.t("devise.failure.locked_with_time", time: remaining_minutes, locale: user_locale)
        else
          flash[:alert] = I18n.t("devise.failure.locked", locale: user_locale)
        end
      else
        flash[:alert] = I18n.t("devise.failure.locked", locale: user_locale)
      end
    elsif user.failed_attempts == (Devise.maximum_attempts - 1)
      flash[:alert] = I18n.t("devise.failure.last_attempt", locale: user_locale)
    end
  end

  # Check if user requires MFA verification
  # This method is preserved for potential future use but currently MFA check is integrated in check_mfa_before_auth
  def check_mfa_required
    return false unless sign_in_params[:email].present? && sign_in_params[:password].present?

    # Find user by email
    user = Decidim::User.find_by(email: sign_in_params[:email], organization: current_organization)
    return false unless user

    # Verify password is correct
    return false unless user.valid_password?(sign_in_params[:password])

    # Check if user requires MFA verification
    # Note: additional_data can be nil, so we use safe navigation and convert nil to false
    mfa_enabled = user.additional_data&.mfa_enabled? == true

    if mfa_enabled && !user.admin? && !user.managed?

      # Generate and send new verification code for this login attempt
      service = Decidim::Volunteering::MultiFactorAuthService.new(user.additional_data)
      service.send_login_code

      # Store user ID in session for MFA verification
      # IMPORTANT: User is NOT logged in yet - we're preventing Devise from logging them in
      session[:pending_mfa_user_id] = user.id

      # Use user's saved locale preference, fall back to session locale or current_locale
      mfa_locale = user.locale.presence || session[:user_locale] || current_locale

      # Set flash message for MFA page (using user's locale)
      flash[:notice] = I18n.t("multi_factor_verification.code_sent", scope: "decidim.volunteering", locale: mfa_locale)

      # Redirect to MFA verification page WITHOUT logging in
      redirect_to decidim_volunteering_multi_factor_auth.new_multi_factor_verification_path(locale: mfa_locale)
      return true
    end

    false
  end

end
