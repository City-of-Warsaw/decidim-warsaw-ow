module Decidim
  module Volunteering
    module Institutions
      module Admin
        # Scheduled job for cyclic verification of institutions
        #
        # This job runs daily at 00:20 and checks all confirmed institutions
        # to determine if they require cyclic verification based on their
        # last update or verification date (default: 180 days / 6 months).
        #
        # @example Running the job manually
        #   Decidim::Volunteering::Institutions::Admin::InstitutionCyclicVerificationJob.perform_now
        #
        # @example Setting custom verification days via environment variable
        #   INSTITUTION_CYCLIC_VERIFICATION_DAYS=90
        #
        # @author System
        # @since 2025-07-04
        # @see config/schedule.yml for job scheduling configuration
        # @see config/initializers/decidim.rb for configuration options
        class InstitutionCyclicVerificationJob < ApplicationJob
          queue_as :default

          # Performs the cyclic verification check for confirmed institutions
          #
          # This method:
          # 1. Finds all confirmed institutions (status: confirmed or requires_cyclic_validation)
          # 2. Checks their last update/verification date against 6-month threshold
          # 3. Marks institutions as requiring cyclic verification if threshold is exceeded
          # 4. Logs the number of updated institutions
          #
          # @return [void]
          # @raise [ActiveRecord::RecordInvalid] if institution update fails (should not happen when only updating status)
          def perform
            institutions = Decidim::Volunteering::Institutions::Institution
                          .active
                          .where(status: [Enums::InstitutionStatus::CONFIRMED, Enums::InstitutionStatus::REQUIRES_CYCLIC_VALIDATION])
            updated_count = 0

            Rails.logger.info("CyclicVerificationJob: Starting cyclic verification for #{institutions.count} institutions")

            institutions.find_each do |institution|
              last_update = institution.verification_date
              verification_threshold = Decidim::Volunteering::Institutions.cyclic_verification_days.ago

              Rails.logger.info("CyclicVerificationJob: Checking institution #{institution.id} - last update: #{last_update}, threshold: #{verification_threshold}")
              Rails.logger.info("CyclicVerificationJob: Institution #{institution.id} status: #{institution.status}")
              Rails.logger.info("CyclicVerificationJob: Current time: #{Time.current}, verification threshold: #{verification_threshold}")

              if last_update.nil? || last_update < verification_threshold
                unless institution.status_requires_cyclic_validation?
                  ActiveRecord::Base.transaction do
                    Rails.logger.info("CyclicVerificationJob: Institution #{institution.id} requires cyclic verification")
                    Decidim.traceability.perform_action!(
                      :cyclic_verification_required,
                      institution,
                      system_user(institution.organization)
                    ) do
                      Rails.logger.info("CyclicVerificationJob: Updating institution #{institution.id} to requires_cyclic_validation")
                      # Skip REGON validation when updating only status in cyclic verification job
                      institution.skip_regon_validation = true
                      institution.update!(status: Enums::InstitutionStatus::REQUIRES_CYCLIC_VALIDATION)
                    end
                    updated_count += 1
                  end
                end
              end
            end

            Rails.logger.info("CyclicVerificationJob: Updated #{updated_count} institutions to require cyclic verification")
          end

          private

          # Finds or creates a system user for the given organization
          #
          # Used for traceability purposes when automatically updating institution status.
          # Caches system users per organization to avoid repeated database queries.
          #
          # @param organization [Decidim::Organization] the organization to find system user for
          # @return [Decidim::User] system user for the organization
          def system_user(organization)
            @system_users ||= {}
            @system_users[organization.id] ||= organization.users.find_by(email: organization.users.first&.email) ||
                                               organization.users.system.first ||
                                               organization.users.first
          end
        end
      end
    end
  end
end
