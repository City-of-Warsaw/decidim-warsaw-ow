# frozen_string_literal: true

module Decidim
  module Volunteering
    module Migration
      class VolunteerMigrationController < Decidim::ApplicationController
        # Skip TOS checks for migration controllers
        skip_before_action :store_current_location
        skip_before_action :ensure_authenticated, raise: false
        skip_before_action :ensure_tos_accepted, raise: false
        skip_before_action :ensure_user_tos_accepted, raise: false
        skip_before_action :tos_accepted_by_user

        helper Decidim::VolunteeringPlat::TagsHelper

        rescue_from ActionController::InvalidAuthenticityToken do
          Rails.logger.warn("[VolunteerMigration] CSRF token mismatch for user #{current_user&.email} (ID: #{current_user&.id})")
          flash[:alert] = t("csrf_error", scope: "decidim.volunteering.migration")
          redirect_to decidim_volunteering_migration.volunteer_path
        end

        def show
          # Write to session to refresh the Redis TTL — the form can take significant time to fill in
          session[:migration_form_loaded_at] = Time.current.to_i

          @form = form(VolunteerMigrationForm)

          # Always populate form with user data - even if user data is nil/empty
          @form.map_model(current_user)
        end

        def update
          # Create form instance and manually assign attributes
          @form = form(VolunteerMigrationForm)
          @form.assign_attributes(migration_params)
          Rails.logger.info "=== MIGRATION DEBUG ==="
          Rails.logger.info "Form valid?: #{@form.valid?}"
          Rails.logger.info "Form errors: #{@form.errors.full_messages}" unless @form.valid?
          Rails.logger.info "Form is_adult: #{@form.is_adult.inspect}"
          Rails.logger.info "Form guardian_consent_email: #{@form.guardian_consent_email.inspect}"
          Rails.logger.info "Form tos_agreement: #{@form.tos_agreement.inspect}"
          Rails.logger.info "Form presidential_agreement: #{@form.presidential_agreement.inspect}"
          CompleteVolunteerMigration.call(@form, current_user) do
            on(:ok) do
              flash[:notice] = t("success", scope: "decidim.volunteering.migration")
              redirect_after_migration_success
            end

            on(:minor_pending_consent) do
              handle_minor_pending_consent
            end

            on(:invalid) do
              # Log validation errors for debugging
              if @form.errors.any?
                Rails.logger.warn("[VolunteerMigration] Validation failed for user #{current_user&.email || 'unknown'} (ID: #{current_user&.id || 'N/A'})")
                Rails.logger.warn("[VolunteerMigration] Errors: #{@form.errors.full_messages.join(', ')}")
              end

              flash.now[:alert] = t("error", scope: "decidim.volunteering.migration")
              render :show
            end
          end
        end

        private

        def migration_params
          # Try different parameter keys
          permitted_params = params[:user] || params[:volunteer_migration] || {}

          # If it's an ActionController::Parameters object, permit the expected attributes
          if permitted_params.respond_to?(:permit)
            permitted_params.permit(:first_name, :last_name, :email, :is_adult, :guardian_consent_email, :tos_agreement, :presidential_agreement, :rodo, :presidential_agreement_non_adult, :rodo_non_adult,
                                    :rodo_2_non_adult)
          else
            permitted_params.slice(:first_name, :last_name, :email, :is_adult, :guardian_consent_email, :tos_agreement, :presidential_agreement, :rodo, :presidential_agreement_non_adult, :rodo_non_adult,
                                   :rodo_2_non_adult)
          end
        end

        def redirect_after_migration_success
          redirect_to stored_location_for(current_user) || decidim.root_path
        end

        def handle_minor_pending_consent
          # Set flash message for minor pending consent
          flash[:notice] = t("minor_pending_consent", scope: "decidim.volunteering.migration")

          # Sign out the user since they need guardian consent
          sign_out current_user

          # Redirect to login page or home page
          redirect_to decidim.new_user_session_path
        end

        def form(form_class)
          form_class.from_params({}).with_context(
            current_organization:,
            current_user:
          )
        end
      end
    end
  end
end
