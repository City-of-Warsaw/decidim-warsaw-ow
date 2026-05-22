# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Command to delete user account and handle organization cleanup
      class DeleteUserAccount < Decidim::Command
        def initialize(user, delete_reason = nil)
          @user = user
          @delete_reason = delete_reason
        end

        def call
          return broadcast(:invalid) unless @user

          institution_to_cleanup = nil

          ActiveRecord::Base.transaction do
            institution_to_cleanup = check_institution_cleanup_needed

            # Soft delete the user account
            Decidim.traceability.perform_action!(:delete, @user, @user, resource: { delete_reason: @delete_reason }) do
              soft_delete_user
            end
          end

          # Enqueue institution cleanup OUTSIDE the transaction so that a failed SQL
          # statement inside the transaction cannot prevent the cleanup query from
          # running (PG aborts all subsequent statements in a failed transaction).
          if institution_to_cleanup
            # Delay by a few seconds to ensure the account-deletion transaction is
            # fully visible to the DB before the job reads active_organizers.
            Decidim::Volunteering::Institutions::Admin::CleanupOrphanedInstitutionJob
              .set(wait: 2.seconds)
              .perform_later(institution_to_cleanup.id, @user.id)
          end

          broadcast(:ok)
        rescue ActiveRecord::RecordInvalid => e
          Rails.logger.error "Failed to delete user account: #{e.message}"
          broadcast(:invalid)
        end

        private

        def check_institution_cleanup_needed
          # Only check institution cleanup for users with organizer role
          unless @user.organizer?
            Rails.logger.info "User #{@user.id} is not an organizer, skipping institution cleanup check"
            return nil
          end

          user_additional_data = find_user_additional_data
          unless user_additional_data&.institution
            Rails.logger.info "User #{@user.id} is an organizer but has no institution, skipping cleanup check"
            return nil
          end

          # Lock the institution to prevent race conditions when multiple organizers
          # delete their accounts simultaneously
          institution = user_additional_data.institution.lock!

          # Check if the user is the last active organizer of the institution
          # We consider an organizer active if they have not been soft-deleted
          remaining_organizers = institution.organizers
                                            .joins(:user)
                                            .where(decidim_users: { deleted_at: nil })
                                            .where.not(decidim_user_id: @user.id)

          if remaining_organizers.empty?
            Rails.logger.info "User #{@user.id} is the last active organizer of institution #{institution.id}"
            return institution
          else
            Rails.logger.info "User #{@user.id} is an organizer but not the last one for institution #{institution.id} (#{remaining_organizers.count} remaining)"
          end

          nil
        end

        def soft_delete_user
          user_additional_data = find_user_additional_data

          # Soft delete the user account
          @user.invalidate_all_sessions!
          @user.name = ""
          @user.nickname = ""
          @user.email = ""
          @user.delete_reason = @delete_reason if @delete_reason
          @user.admin = false if @user.admin?
          @user.deleted_at = Time.current
          @user.skip_reconfirmation!
          @user.avatar.purge
          @user.save!

          # Cleanup user additional data
          if user_additional_data
            user_additional_data.first_name = ""
            user_additional_data.last_name = ""
            user_additional_data.phone_number = ""
            user_additional_data.pesel = ""
            user_additional_data.passport_number = ""
            user_additional_data.residence_card_number = ""
            user_additional_data.street_name = ""
            user_additional_data.building_no = ""
            user_additional_data.apartment_no = ""
            user_additional_data.postal_code = ""
            user_additional_data.city = ""
            user_additional_data.certificates = ""
            user_additional_data.identification_photo.purge
            user_additional_data.volunteering_institution_id = nil
            user_additional_data.save!
          end
        end

        def find_user_additional_data
          Decidim::Volunteering::Accounts::UserAdditionalData.find_by(decidim_user_id: @user.id)
        end

        # NOTE: institution cleanup is now handled asynchronously by
        # Decidim::Volunteering::Institutions::Admin::CleanupOrphanedInstitutionJob
        # which is enqueued after the account deletion transaction commits.
      end
    end
  end
end
