# frozen_string_literal: true

module Decidim
  module Devise
    # Custom Devise ConfirmationsController to avoid namespace problems.
    class ConfirmationsController < ::Devise::ConfirmationsController
      include Decidim::DeviseControllers

      def create
        super do |resource|
          resource.errors.delete(:decidim_organization_id) if resource.errors.any?
        end
      end

      # Since we are using a single Devise installation for multiple
      # organizations, and user emails can be repeated across organizations,
      # we need to identify the user by both the email and the organization.
      # Setting the organization ID here will be used by Devise internally to
      # find the correct user.
      #
      # Note that in order for this to work we need to define the `confirmation_keys`
      # Devise attribute in the `Decidim::User` model to include the
      # `decidim_organization_id` attribute.
      def resource_params
        super.merge(decidim_organization_id: current_organization.id)
      end

      def after_confirmation_path_for(_resource_name, _resource)
        # Don't automatically sign in the user after confirmation
        # Instead, redirect to login page with a success message
        flash[:notice] = I18n.t("devise.confirmations.confirmed_please_sign_in")
        new_user_session_path
      end
    end
  end
end
