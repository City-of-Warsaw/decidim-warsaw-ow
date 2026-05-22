# frozen_string_literal: true

module Decidim
  module Devise
    # This controller customizes the behaviour of Devise::Invitable.
    class InvitationsController < ::Devise::InvitationsController
      include Decidim::DeviseControllers
      include NeedsTosAccepted
      helper Decidim::VolunteeringPlat::TagsHelper

      helper Decidim::PasswordsHelper

      before_action :configure_permitted_parameters

      def edit
        set_minimum_password_length
        resource.invitation_token = params[:invitation_token]
        @form = nil
        @form = if resource.roles.include?(Decidim::VolunteeringPlat.role("volunteer"))
                  form(Decidim::Volunteering::Invitations::VolunteerInvitationForm).from_model(resource)
                else
                  form(Decidim::Volunteering::Invitations::UserInvitationForm).from_model(resource)
                end
        @form.invitation_token = params[:invitation_token]

        render :edit
      end

      # We do not users to create invitations, so we just redirect them to the
      # homepage.
      def authenticate_inviter!
        redirect_to root_path
      end

      # Overwrite the method that returns the path after a user accepts an
      # invitation. Don't automatically sign in - redirect to login page.
      def after_accept_path_for(resource)
        flash[:notice] = t("decidim.volunteering.invitations.invitation_accepted_please_sign_in")
        new_user_session_path
      end

      # Override update to prevent automatic sign in after accepting invitation
      def update
        raw_invitation_token = update_resource_params[:invitation_token]
        
        super do |resource|
          # Store the resource for later use
          @accepted_resource = resource
        end
        
        # After Devise processes everything, force sign out
        if @accepted_resource && @accepted_resource.errors.empty? && @accepted_resource.invitation_accepted?
          sign_out(@accepted_resource)
        end
      end

      # When a managed user accepts the invitation is promoted to non-managed user.
      def accept_resource
        @user = resource_class.find_by_invitation_token(params[:user][:invitation_token], true)
        @form = if @user.roles.include?(Decidim::VolunteeringPlat.role("volunteer"))
                  form(Decidim::Volunteering::Invitations::VolunteerInvitationForm).from_params(params[:user].merge(current_locale:))
                else
                  form(Decidim::Volunteering::Invitations::UserInvitationForm).from_params(params[:user].merge(current_locale:))
                end

        validation_failed = false
        Decidim::Volunteering::Invitations::UpdateInvitedUser.call(@form, @user) do
          on(:invalid) do |user, token|
            validation_failed = true
            flash.now[:alert] = t("error", scope: "decidim.devise.registrations.create")
            # Don't render here - let the parent controller handle it
            # Mark resource as invalid so Devise knows validation failed
            user.errors.add(:base, :invalid)
          end
        end

        # If custom validation failed, return the user with errors
        return @user if validation_failed

        resource = resource_class.accept_invitation!(update_resource_params)

        if resource.valid? && resource.invitation_accepted?
          # Newsletter subscription is now handled by UpdateInvitedUser command via rodo checkbox
          resource.update!(managed: false) if resource.managed?
          resource.update!(accepted_tos_version: resource.organization.tos_version)
        end

        resource
      end

      protected

      def invite_redirect_path
        path = params[:invite_redirect]
        return unless path
        return unless path.starts_with?(%r{^/[a-z0-9]+})

        path
      end

      def configure_permitted_parameters
        devise_parameter_sanitizer.permit(:accept_invitation, keys: [
          :nickname, 
          :tos_agreement, 
          :newsletter_notifications
        ])
      end
    end
  end
end
