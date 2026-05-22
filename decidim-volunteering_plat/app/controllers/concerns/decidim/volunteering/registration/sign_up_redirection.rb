# frozen_string_literal: true

module Decidim
  module Volunteering
    module Registration
      module SignUpRedirection
        extend ActiveSupport::Concern

        included do

          before_action :redirect_to_registration

          def redirect_to_registration
            controller_name = ActionDispatch::Request.new({}).controller_class_for(params[:controller])

            return unless controller_name == Decidim::Devise::RegistrationsController
            # Don't redirect if there's an invitation token - user should go directly to join form
            return if params[:invitation_token].present?

            redirect_to decidim_volunteering_registration.registration_type_selection_path
          end
        end
      end
    end
  end
end
