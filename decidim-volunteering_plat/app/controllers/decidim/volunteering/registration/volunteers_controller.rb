# frozen_string_literal: true

module Decidim
  module Volunteering
    module Registration
      class VolunteersController < RegistrationController

        helper Decidim::VolunteeringPlat::TagsHelper

        before_action :require_no_authentication
        before_action :check_registration_enabled

        def new
          @form = form(VolunteerRegistrationForm).from_params(
            user: { sign_up_as: "user" }
          )
        end

        def create
          @form = form(VolunteerRegistrationForm).from_params(params[:user].merge(current_locale:))

          CreateVolunteerUser.call(@form) do
            on(:ok) do |user|
              process_after_success_registration(user)
            end

            on(:invalid) do
              # Log validation errors for debugging
              if @form.errors.any?
                Rails.logger.warn("[VolunteerRegistration] Validation failed for email #{@form.email || 'unknown'}")
                Rails.logger.warn("[VolunteerRegistration] Errors: #{@form.errors.full_messages.join(', ')}")
              end

              flash.now[:alert] = t("error", scope: "decidim.devise.registrations.create")
              render :new
            end
          end
        end

        private

        def require_no_authentication
          if user_signed_in?
            flash[:alert] = t("decidim.volunteering.registration.volunteers.already_authenticated")
            redirect_to decidim.root_path
          end
        end

        def check_registration_enabled
          disabled_value = Rails.application.secrets.registration[:volunteer_disabled]
          return unless disabled_value == true

          flash[:alert] = t("decidim.volunteering.registration.volunteers.registration_disabled")
          redirect_to decidim.root_path
        end
      end
    end
  end
end
