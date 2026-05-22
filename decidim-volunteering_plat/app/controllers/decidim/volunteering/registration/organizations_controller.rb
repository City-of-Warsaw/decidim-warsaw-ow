# frozen_string_literal: true

module Decidim
  module Volunteering
    module Registration
      class OrganizationsController < RegistrationController

        helper Decidim::VolunteeringPlat::TagsHelper

        before_action :require_no_authentication

        def new
          @form = form(InstitutionRegistrationForm).from_params(
            user: { sign_up_as: "user" }
          )
        end

        def create
          @form = form(InstitutionRegistrationForm).from_params(params[:user].merge(current_locale:))

          CreateOrganizerUser.call(@form) do
            on(:ok) do |user|
              process_after_success_registration(user)
            end

            on(:invalid) do
              # Log validation errors for debugging
              if @form.errors.any?
                Rails.logger.warn("[OrganizerRegistration] Validation failed for email #{@form.email || 'unknown'}")
                Rails.logger.warn("[OrganizerRegistration] Errors: #{@form.errors.full_messages.join(', ')}")

                # Log nested institution errors if present
                if @form.institution&.errors&.any?
                  Rails.logger.warn("[OrganizerRegistration] Institution errors: #{@form.institution.errors.full_messages.join(', ')}")
                end
              end

              flash.now[:alert] = t("error", scope: "decidim.devise.registrations.create")
              render :new
            end
          end
        end

        private

        def require_no_authentication
          if user_signed_in?
            flash[:alert] = t("decidim.volunteering.registration.organizations.already_authenticated")
            redirect_to decidim.root_path
          end
        end
      end
    end
  end
end
