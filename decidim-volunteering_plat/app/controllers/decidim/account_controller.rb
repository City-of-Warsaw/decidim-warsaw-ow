# frozen_string_literal: true

module Decidim
  # The controller to handle the user's account page.
  class AccountController < Decidim::ApplicationController
    include Decidim::UserProfile
    include Decidim::Volunteering::ApplicationHelper

    helper Decidim::PasswordsHelper
    helper Decidim::VolunteeringPlat::TagsHelper

    helper_method :blank_language, :id_for_language, :languages_list, :language_levels_list

    def show
      enforce_permission_to(:show, :user, current_user:)

      # Set return URL if provided as parameter
      if params[:return_to].present?
        session[:return_to_after_profile_update] = params[:return_to]
      else
        session.delete(:return_to_after_profile_update)
      end

      @account = form(AccountForm).from_model(current_user).with_context(current_user:, current_organization:, additional_data_required: session[:return_to_after_profile_update].present?)
      @account.password = nil
    end

    def update
      enforce_permission_to(:update, :user, current_user:)
      @account = form(AccountForm).from_params(
        account_params,
        additional_data_required: session[:return_to_after_profile_update].present?
      )
      UpdateAccount.call(@account) do
        on(:ok) do |email_is_unconfirmed|

          flash_message = if email_is_unconfirmed
                            t("account.update.success_with_email_confirmation", scope: "decidim")
                          else
                            t("account.update.success", scope: "decidim")
                          end

          if session[:return_to_after_profile_update].present?
            return_url = session.delete(:return_to_after_profile_update)
            flash[:notice] = t("accounts.update.success_offer_registration", scope: "decidim")
            bypass_sign_in(current_user)
            redirect_to return_url
            return
          end

          flash[:notice] = flash_message
          bypass_sign_in(current_user)
          redirect_to account_path(locale: current_user.reload.locale)
        end

        on(:invalid) do |password|
          fetch_entered_password(password)
          flash[:alert] = t("account.update.error", scope: "decidim")
          render action: :show
        end
      end
    end

    def delete
      enforce_permission_to(:delete, :user, current_user:)
      @user_data = Decidim::Volunteering::Accounts::UserAdditionalData.find_by(decidim_user_id: current_user.id)
      @is_last_organizer = nil
      if @user_data&.institution
        @remaining_organizers = @user_data.institution.organizers
                                          .joins(:user)
                                          .where(decidim_users: { deleted_at: nil })
                                          .where.not(decidim_user_id: current_user.id)
        @is_last_organizer = @remaining_organizers.empty?
      end
      @form = form(DeleteAccountForm).from_model(current_user)
    end

    def destroy
      enforce_permission_to(:delete, :user, current_user:)
      @form = form(DeleteAccountForm).from_params(params)

      DestroyAccount.call(@form) do
        on(:ok) do
          sign_out(current_user)
          flash[:notice] = t("account.destroy.success", scope: "decidim")
        end

        on(:invalid) do
          flash[:alert] = t("account.destroy.error", scope: "decidim")
        end
      end

      redirect_to decidim.root_path
    end

    def resend_confirmation_instructions
      enforce_permission_to(:update, :user, current_user:)

      ResendConfirmationInstructions.call(current_user) do
        on(:ok) do
          respond_to do |format|
            handle_alert(:success, t("resend_successfully", scope: "decidim.account.email_change", unconfirmed_email: current_user.unconfirmed_email))
            format.js
          end
        end

        on(:invalid) do
          respond_to do |format|
            handle_alert(:alert, t("resend_error", scope: "decidim.account.email_change"))
            format.js
          end
        end
      end
    end

    def cancel_email_change
      enforce_permission_to(:update, :user, current_user:)

      if current_user.unconfirmed_email
        current_user.update(unconfirmed_email: nil)

        respond_to do |format|
          handle_alert(:success, t("cancel_successfully", scope: "decidim.account.email_change"))
          format.js
        end
      else
        respond_to do |format|
          handle_alert(:alert, t("cancel_error", scope: "decidim.account.email_change"))
          format.js
        end
      end
    end

    def languages_list
      @languages ||= language_options
    end

    def language_levels_list
      @language_levels ||= proficiency_options
    end

    def blank_language
      @blank_language ||= Decidim::Volunteering::Accounts::LanguageForm.new
    end

    def id_for_language(language)
      "language_#{language.to_param}"
    end

    private

    def handle_alert(alert_class, text)
      @alert_class = alert_class
      @text = text
    end

    def account_params
      result = params[:user].to_unsafe_h
      result
    end

    def fetch_entered_password(password)
      @account.password = password
    end
  end
end
