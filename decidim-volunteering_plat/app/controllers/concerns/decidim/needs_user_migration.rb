# frozen_string_literal: true

module Decidim
  # Shared behavior for controllers that require user migration completion
  module NeedsUserMigration
    extend ActiveSupport::Concern

    included do
      before_action :user_migration_required
      helper_method :migrated_user?, :migrated_user_data, :migration_form_path
    end

    private

    def user_migration_required
      Rails.logger.info "Checking if user migration is required for #{current_user&.email} at #{request.path}"
      return true unless request.format.html?
      return true unless current_user
      return true unless migrated_user?
      return if migration_completed?
      return if permitted_paths?
      return if controller_name == "volunteer_migration" && controller_path.include?("migration")
      return if controller_name == "organizer_migration" && controller_path.include?("migration")

      redirect_to_migration_form
    end

    def migrated_user?
      @migrated_user ||= current_user.present? && migrated_user_data&.migrated?
    end

    def migrated_user_data
      @migrated_user_data ||= current_user&.volunteering_user_additional_data
    end

    def migration_completed?
      return false unless migrated_user_data
      return false if migrated_user_data&.migrated == true
      
      # Check if the user has accepted TOS and completed required data
      current_user.tos_accepted? && migration_data_complete?
    end

    def migration_data_complete?
      return false unless migrated_user_data
      
      # Check user role to determine required data
      if current_user.organizer? || migrated_user_data.volunteering_institution_id.present?
        # Organizer - must have institution data
        migrated_user_data.volunteering_institution_id.present?
      else
        # Volunteer - must specify if adult (is_adult field must be set)
        migrated_user_data.is_adult.present?
      end
    end

    def permitted_paths?
      permitted_paths = [
        migration_form_path,
        decidim.delete_account_path,
        decidim.accept_tos_path,
        decidim.download_your_data_path,
        decidim.export_download_your_data_path,
        decidim.download_file_download_your_data_path,
        "/migration/volunteer",
        "/migration/organizer"
      ]
      # Ensure that path with or without query string passes
      permitted_paths.find { |el| el.split("?").first == request.path }
    end

    def migration_form_path
      if current_user.organizer? || migrated_user_data&.volunteering_institution_id.present?
        decidim_volunteering_migration.organizer_path
      else
        decidim_volunteering_migration.volunteer_path
      end
    end

    def redirect_to_migration_form
      # Store the location where the user needs to be redirected after
      # migration is completed.
      store_location_for(
        current_user,
        stored_location_for(current_user) || request.path
      )

      flash[:notice] = flash[:notice] if flash[:notice]
      flash[:secondary] = t("migration.alert", scope: "decidim.volunteering")
      redirect_to migration_form_path
    end
  end
end
