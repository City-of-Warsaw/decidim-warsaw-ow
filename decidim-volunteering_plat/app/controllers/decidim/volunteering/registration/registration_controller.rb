# frozen_string_literal: true

module Decidim
  module Volunteering
    module Registration
      class RegistrationController < Decidim::Devise::RegistrationsController
        helper VolunteeringPlat::DecidimJsMessagesHelper

        before_action :check_sign_up_enabled

        private

        def require_no_authentication
          if user_signed_in?
            message_key = "decidim.volunteering.registration.joins.already_authenticated"
            flash[:alert] = t(message_key)
            redirect_to decidim.root_path
          end
        end

        def process_after_success_registration(user)
          if user.active_for_authentication?
            set_flash_message! :notice, :signed_up
            sign_up(:user, user)
            respond_with user, location: after_sign_up_path_for(user)
          else
            set_flash_message! :notice, :"signed_up_but_#{user.inactive_message}"
            expire_data_after_sign_in!
            respond_with user, location: after_inactive_sign_up_path_for(user)
          end
        end

        def check_sign_up_enabled
          redirect_to decidim.new_user_session_path unless current_organization.sign_up_enabled?
        end
      end
    end
  end
end
