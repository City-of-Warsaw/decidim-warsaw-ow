# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        # Background job to delete an institution that has been left without active organizers
        # after an organizer deleted their own account.
        #
        # This runs asynchronously so that the institution cleanup does not execute inside
        # the user-account-deletion transaction. Running inside that transaction was causing
        # PG::InFailedSqlTransaction errors when anything earlier in the transaction aborted
        # the connection (e.g. a uniqueness-constraint violation on empty email/nickname).
        #
        # The job re-checks all preconditions before acting so it is safe to enqueue even if
        # the institution state changes between enqueueing and execution.
        #
        # @param institution_id [Integer] ID of the institution to inspect and potentially delete
        # @param triggered_by_user_id [Integer] ID of the user who deleted their account (for audit log)
        class CleanupOrphanedInstitutionJob < ApplicationJob
          queue_as :default

          def perform(institution_id, triggered_by_user_id)
            institution = Decidim::Volunteering::Institutions::Institution.find_by(id: institution_id)

            unless institution
              Rails.logger.warn "CleanupOrphanedInstitutionJob: institution #{institution_id} not found, skipping"
              return
            end

            # Use a system/admin user for the audit trail if the triggering user no longer exists
            # (their account was just deleted, so their record is soft-deleted)
            acting_user = Decidim::User.find_by(id: triggered_by_user_id) ||
                          Decidim::User.find_by(admin: true)

            unless acting_user
              Rails.logger.error "CleanupOrphanedInstitutionJob: cannot find acting user for institution #{institution_id}, skipping"
              return
            end

            Rails.logger.info "CleanupOrphanedInstitutionJob: checking institution #{institution.id}"

            unless institution.can_be_deleted?
              Rails.logger.warn "CleanupOrphanedInstitutionJob: institution #{institution.id} cannot be deleted (still has active organizers), skipping"
              return
            end

            Decidim::Volunteering::Institutions::Admin::DeleteInstitution.call(institution, acting_user) do
              on(:ok) do
                Rails.logger.info "CleanupOrphanedInstitutionJob: institution #{institution.id} successfully deleted"
              end

              on(:invalid) do |reason|
                Rails.logger.error "CleanupOrphanedInstitutionJob: failed to delete institution #{institution.id}: #{reason}"
              end
            end
          end
        end
      end
    end
  end
end
