# frozen_string_literal: true

module Decidim
  module Volunteering
    module Users
      class UnconfirmedUsersCleanupJob < ApplicationJob
        queue_as :default

        def perform
          unconfirmed_users = find_expired_unconfirmed_users
          Rails.logger.info "[UnconfirmedUsersCleanupJob] Found #{unconfirmed_users.count} users with own email or guardian consent unconfirmed for over 24 hours."

          processed_count = 0
          error_count = 0
          skipped_count = 0

          unconfirmed_users.find_each do |user|
            begin
              # Additional safety check - skip if user is confirmed (race condition protection)
              if user.confirmed_at.present? && !user.additional_data&.guardian_consent_pending?
                Rails.logger.warn "[UnconfirmedUsersCleanupJob] SKIPPED - User already confirmed during job execution: email=#{user.email}, id=#{user.id}, confirmed_at=#{user.confirmed_at}"
                skipped_count += 1
                next
              end

              # Additional safety check - skip if user has no additional_data
              if user.additional_data.nil?
                Rails.logger.warn "[UnconfirmedUsersCleanupJob] SKIPPED - User has no additional_data (manually modified account?): email=#{user.email}, id=#{user.id}, roles=#{user.roles}, created_at=#{user.created_at}"
                skipped_count += 1
                next
              end

              # Additional safety check - skip if user is migrated
              if user.additional_data.migrated?
                Rails.logger.warn "[UnconfirmedUsersCleanupJob] SKIPPED - User is migrated (should not happen): email=#{user.email}, id=#{user.id}, migrated=#{user.additional_data.migrated}"
                skipped_count += 1
                next
              end

              # Perform deletion in transaction
              ActiveRecord::Base.transaction do
                Rails.logger.info "[UnconfirmedUsersCleanupJob] Deleting unconfirmed user: email=#{user.email}, id=#{user.id}, created_at=#{user.created_at}, roles=#{user.roles}"
                cleanup_user_dependencies(user)
                user.destroy!
                processed_count += 1
              end
            rescue StandardError => e
              error_count += 1
              Rails.logger.error "[UnconfirmedUsersCleanupJob] ERROR - Failed to delete user: email=#{user.email}, id=#{user.id}, error=#{e.class.name}, message=#{e.message}, backtrace=#{e.backtrace.first(5).join(', ')}"
            end
          end

          Rails.logger.info "[UnconfirmedUsersCleanupJob] Cleanup completed: processed=#{processed_count}, skipped=#{skipped_count}, errors=#{error_count}"
        end

        private

        # Requirement 1.1.3: an account is removed 24 hours after the registration form was submitted when
        # the user's own email is not confirmed or, for a minor volunteer, the guardian has not given consent
        # (even if the volunteer confirmed their own email). For invited users the registration form is
        # submitted when the invitation is accepted. Resending the consent request does not extend this period.
        def find_expired_unconfirmed_users
          cutoff = 24.hours.ago

          # Use correct association name :additional_data instead of :volunteering_user_additional_data
          Decidim::User
            .left_outer_joins(:additional_data)
            .where(<<~SQL.squish, cutoff, cutoff)
              (decidim_users.confirmed_at IS NULL AND decidim_users.created_at < ?)
              OR (decidim_volunteering_user_additional_data.is_adult = FALSE
                  AND decidim_volunteering_user_additional_data.guardian_consent_email <> ''
                  AND decidim_volunteering_user_additional_data.guardian_consent_confirmation_date IS NULL
                  AND decidim_volunteering_user_additional_data.guardian_consent_confirmation_sent IS NOT NULL
                  AND COALESCE(decidim_users.invitation_accepted_at, decidim_users.created_at) < ?)
            SQL
            .where("decidim_users.admin = ?", false)
            .where("decidim_users.roles && ARRAY[?]::varchar[]", [
              Decidim::VolunteeringPlat.role(:volunteer),
              Decidim::VolunteeringPlat.role(:organizer)
            ])
            .where("decidim_volunteering_user_additional_data.migrated IS NULL OR decidim_volunteering_user_additional_data.migrated = ?", false)
        end

        def cleanup_user_dependencies(user)
          # Check if user is an organizer with an institution
          if user.additional_data&.institution.present?
            institution = user.additional_data.institution
            organizers_count = institution.organizers.count

            # Log warning if this is the only organizer in the institution
            if organizers_count == 1
              offers_count = institution.offers.count
              drafts_count = institution.drafts.count

              # Detach user from institution first
              user.additional_data.volunteering_institution_id = nil
              user.additional_data.save!

              # If institution is new (unverified) and has no offers, delete it immediately
              if institution.status == "new" && offers_count.zero? && drafts_count.zero?
                Rails.logger.warn "[UnconfirmedUsersCleanupJob] WARNING - Deleting orphaned institution (new, no offers): user_email=#{user.email}, user_id=#{user.id}, institution_id=#{institution.id}, institution_name=#{institution.name}"

                # Use delete instead of destroy to skip callbacks that might fail on orphaned data
                # First delete attachments manually
                institution.logo.purge if institution.logo.attached?

                # Delete invitations
                Decidim::Volunteering::Institutions::Invitation.where(institution_id: institution.id).delete_all

                # Delete drafts
                institution.drafts.delete_all

                # Delete institution without callbacks
                institution.delete
              else
                Rails.logger.warn "[UnconfirmedUsersCleanupJob] WARNING - Institution will remain orphaned (requires manual review): user_email=#{user.email}, user_id=#{user.id}, institution_id=#{institution.id}, institution_name=#{institution.name}, institution_status=#{institution.status}, offers_count=#{offers_count}, drafts_count=#{drafts_count}"
              end
            else
              Rails.logger.info "[UnconfirmedUsersCleanupJob] Institution has #{organizers_count - 1} other organizers: institution_id=#{institution.id}, institution_name=#{institution.name}"
              # Detach user from institution
              user.additional_data.volunteering_institution_id = nil
              user.additional_data.save!
            end
          end

          # Delete bulletin list subscriptions
          Decidim::Bulletin::ListSubscription.where(user: user).destroy_all

          # Delete invitations sent by this user
          Decidim::Volunteering::Institutions::Invitation.where(invited_by: user).destroy_all

          # Delete invitations accepted by this user
          Decidim::Volunteering::Institutions::Invitation.where(accepted_by: user).destroy_all

          # Delete work cards for this user
          Decidim::Volunteering::WorkCard.where(user: user).destroy_all

          # Delete generated documents by this user
          Decidim::Volunteering::DocumentGenerator::GeneratedDocument.where(generated_by: user).destroy_all

          # Delete document templates authored by this user
          Decidim::Volunteering::DocumentGenerator::DocumentTemplate.where(author: user).destroy_all

          # Delete messages sent by this user (will cascade to message_recipients via dependent: :destroy)
          Decidim::Volunteering::Messaging::Message.where(sender: user).destroy_all

          # Delete message recipients for this user
          Decidim::Volunteering::Messaging::MessageRecipient.where(recipient: user).destroy_all

          # Delete offer files added by this user
          Decidim::Volunteering::Offers::OfferFile.where(user: user).destroy_all

          # Delete offer catalogs added by this user
          # Delete offer catalogs added by this user
          Decidim::Volunteering::Offers::OfferCatalog.where(user: user).destroy_all
        end
      end
    end
  end
end

