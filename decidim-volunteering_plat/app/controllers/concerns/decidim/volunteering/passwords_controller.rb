# frozen_string_literal: true

module Decidim
  module Volunteering
    module PasswordsController
      extend ActiveSupport::Concern

      included do
        def create
          if user&.admin?
            set_flash_message(:notice, 'send_paranoid_instructions', scope: 'devise.passwords')
            respond_with({}, location: after_sending_reset_password_instructions_path_for(resource_name))
            return
          end
          self.resource = resource_class.send_reset_password_instructions(resource_params)
          yield resource if block_given?

          if successfully_sent?(resource)
            respond_with({}, location: after_sending_reset_password_instructions_path_for(resource_name))
          else
            respond_with(resource)
          end
        end

        def edit
          # Check if reset password token is valid and not expired
          self.resource = resource_class.new
          resource.reset_password_token = params[:reset_password_token]

          # Validate the token and check if it's expired
          if params[:reset_password_token].blank? || !valid_reset_token?
            flash[:alert] = I18n.t("devise.passwords.edit.expired_token")
            redirect_to new_password_path(resource_name)
            return
          end

          # Set the token for the form if valid
          resource.reset_password_token = params[:reset_password_token]
        end

        def update
          # First check if token is still valid before processing update
          if params[resource_name] && params[resource_name][:reset_password_token].present?
            temp_resource = resource_class.new
            temp_resource.reset_password_token = params[resource_name][:reset_password_token]

            unless valid_reset_token?(temp_resource.reset_password_token)
              flash[:alert] = I18n.t("devise.passwords.edit.expired_token")
              redirect_to new_password_path(resource_name)
              return
            end
          end

          self.resource = resource_class.reset_password_by_token(resource_params)
          yield resource if block_given?

          if resource.errors.empty?
            resource.unlock_access! if unlockable?(resource)
            # Don't automatically sign in the user after password reset
            # Instead, redirect to login page with a success message
            flash[:notice] = I18n.t("devise.passwords.updated_please_sign_in")
            respond_with resource, location: new_user_session_path
          else
            set_minimum_password_length
            respond_with resource
          end
        end

        private

        def user
          @user ||= resource_class.select(:email, :admin).find_by(email: resource_params[:email])
        end

        def valid_reset_token?(token = nil)
          token_to_check = token || params[:reset_password_token]
          return false if token_to_check.blank?

          # Find user by reset password token
          user_with_token = resource_class.with_reset_password_token(token_to_check)
          return false unless user_with_token

          # Check if token is expired based on Devise configuration
          # Use the model's class method to access Devise configuration
          if resource_class.reset_password_within && user_with_token.reset_password_sent_at
            expiration_time = user_with_token.reset_password_sent_at + resource_class.reset_password_within
            return false if Time.current > expiration_time
          end

          true
        end
      end
    end
  end
end
