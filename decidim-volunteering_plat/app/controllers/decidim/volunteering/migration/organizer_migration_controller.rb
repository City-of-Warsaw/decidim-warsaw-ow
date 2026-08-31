# frozen_string_literal: true

module Decidim
  module Volunteering
    module Migration
      class OrganizerMigrationController < Decidim::ApplicationController
        include Decidim::VolunteeringPlat::DataFormattingHelper

        helper VolunteeringPlat::DecidimJsMessagesHelper
        helper Decidim::VolunteeringPlat::TagsHelper

        # Skip TOS checks for migration controllers but require authentication
        skip_before_action :store_current_location
        # Don't skip authentication - user must be logged in
        # skip_before_action :ensure_authenticated, raise: false
        skip_before_action :ensure_tos_accepted, raise: false
        skip_before_action :ensure_user_tos_accepted, raise: false
        skip_before_action :tos_accepted_by_user

        rescue_from ActionController::InvalidAuthenticityToken do
          Rails.logger.warn("[OrganizerMigration] CSRF token mismatch for user #{current_user&.email} (ID: #{current_user&.id})")
          flash[:alert] = t("csrf_error", scope: "decidim.volunteering.migration")
          redirect_to decidim_volunteering_migration.organizer_path
        end

        def show
          # Ensure user is authenticated
          return redirect_to decidim.new_user_session_path unless current_user

          # Write to session to refresh the Redis TTL — the form can take significant time to fill in
          session[:migration_form_loaded_at] = Time.current.to_i

          additional_data = current_user.volunteering_user_additional_data

          @form = form(OrganizerMigrationForm)

          # Always populate form with user data - even if user data is nil/empty
          @form.map_model(migrated_user_data)
        end

        def update
          # Get data from the correct parameter namespace - permit all keys to convert to hash safely
          migration_params = params[:organizer_migration]&.permit! || {}
          user_params = params[:user]&.permit! || {}

          # Merge the data from both sources
          combined_params = migration_params.merge(user_params)

          # Ensure readonly fields are populated from user data
          additional_data = current_user.volunteering_user_additional_data
          # Allow user to input first_name and last_name manually during migration
          combined_params[:email] = current_user.email

          # If organizer_phone_number is not provided or empty, use the one from additional_data
          if combined_params[:organizer_phone_number].blank?
            combined_params[:organizer_phone_number] = additional_data&.phone_number || ""
          end

          # Handle social media arrays
          if combined_params[:social_media_labels].present? && combined_params[:social_media_urls].present?
            combined_params[:social_media_labels] = Array(combined_params[:social_media_labels])
            combined_params[:social_media_urls] = Array(combined_params[:social_media_urls])
          end

          @form = OrganizerMigrationForm.from_params(combined_params.merge(current_locale:)).with_context(
            current_organization: current_organization,
            current_user: current_user
          )

          CompleteOrganizerMigration.call(@form, current_user) do
            on(:ok) do
              flash[:notice] = t("success", scope: "decidim.volunteering.migration")
              redirect_after_migration_success
            end

            on(:invalid) do
              # Log validation errors for debugging
              if @form.errors.any?
                Rails.logger.warn("[OrganizerMigration] Validation failed for user #{current_user.email} (ID: #{current_user.id})")
                Rails.logger.warn("[OrganizerMigration] Errors: #{@form.errors.full_messages.join(', ')}")

                # Log nested institution errors if present
                if @form.institution&.errors&.any?
                  Rails.logger.warn("[OrganizerMigration] Institution errors: #{@form.institution.errors.full_messages.join(', ')}")
                end
              end

              flash.now[:alert] = t("error", scope: "decidim.volunteering.migration")
              render :show
            end
          end
        end

        private

        def migrated_user_data
          @migrated_user_data ||= current_user&.volunteering_user_additional_data
        end

        def redirect_after_migration_success
          redirect_to stored_location_for(current_user) || decidim.root_path
        end

        def form(form_class)
          form_class.from_params({}).with_context(
            current_organization: current_organization,
            current_user: current_user
          )
        end
      end
    end
  end
end
