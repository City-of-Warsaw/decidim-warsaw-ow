# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      module DestroyAccount
        extend ActiveSupport::Concern

        included do
          def destroy_user_account!
            current_user.invalidate_all_sessions!
            institution_to_cleanup = check_institution_cleanup_needed

            # Log the self-destruction action
            user_name = "#{current_user.additional_data&.first_name} #{current_user.additional_data&.last_name}".strip
            user_email = current_user.email
            user_id = current_user.id

            Decidim.traceability.perform_action!(
              :delete,
              current_user,
              current_user,
              {
                resource_title: user_name.present? ? user_name : user_email,
                resource_url: "",
                email: user_email,
                user_id: user_id,
                extra: {
                  self_destroyed: true,
                  delete_reason: @form.delete_reason
                }
              }
            ) do

              current_user.name = ""
              current_user.nickname = ""
              current_user.email = ""
              current_user.delete_reason = @form.delete_reason
              current_user.admin = false if current_user.admin?
              current_user.deleted_at = Time.current
              current_user.skip_reconfirmation!
              current_user.avatar.purge
              current_user.encrypted_password = ""
              current_user.current_sign_in_at = nil
              current_user.current_sign_in_ip = nil
              current_user.last_sign_in_at = nil
              current_user.last_sign_in_ip = nil
              current_user.sign_in_count = 0
              # Remove all roles EXCEPT vplat_volunteer role
              # Preserve vplat_volunteer role so volunteers remain visible in admin volunteer
              # reports/forms (e.g. /admin/volunteers_data) for historical/audit purposes
              current_user.roles = current_user.roles.select { |role| role == "vplat_volunteer" }

              current_user.additional_data.first_name = ""
              current_user.additional_data.last_name = ""
              current_user.additional_data.phone_number = ""
              current_user.additional_data.pesel = ""
              current_user.additional_data.passport_number = ""
              current_user.additional_data.residence_card_number = ""
              current_user.additional_data.street_name = ""
              current_user.additional_data.building_no = ""
              current_user.additional_data.apartment_no = ""
              current_user.additional_data.postal_code = ""
              current_user.additional_data.city = ""
              current_user.additional_data.certificates = ""
              current_user.additional_data.identification_photo.purge
              current_user.additional_data.volunteering_institution_id = nil

              current_user.newsletter_notifications = false if current_user.respond_to?(:newsletter_notifications=)

              # Do NOT destroy applications - preserve them for admin history/audit
              # Instead, update their status to indicate account deletion
              offer_applications = Decidim::Volunteering::Offers::OfferApplication.where(user: current_user)
              offer_applications.find_each do |application|
                offer = application.offer
                # Notify organizer only if application was accepted, the institution exists,
                # is not deleted, and still has active organizers (organizer account not deleted)
                if application.application_status == "accepted" &&
                   offer.institution.present? &&
                   !offer.institution.deleted? &&
                   offer.institution.active_organizers.any?
                  # Send email notification with the volunteer name captured before data clearing
                  Decidim::Volunteering::Offers::VolunteerAccountDeletedMailer.notify_organizer_about_deleted_account(current_user, offer, volunteer_name: user_name).deliver_now

                  # Send in-app notification
                  # Use offer as resource (stable, won't be deleted)
                  affected_users = offer.institution.active_organizers.map(&:user).uniq
                  Decidim::EventsManager.publish(
                    event: "decidim.events.volunteering.offers.volunteer_account_deleted",
                    event_class: Decidim::Volunteering::Offers::Admin::Offers::VolunteerAccountDeletedEvent,
                    resource: offer,
                    affected_users: affected_users,
                    extra: {
                      offer_id: offer.id,
                      offer_title: offer.title
                    }
                  )
                end
                # Change status to resignation to remove from active lists
                # but keep the record for admin history
                application.update_columns(
                  application_status: "resignation",
                  updated_at: Time.current
                )
              end

              # For event applications, we can safely delete them as they're not used in admin reports
              # and don't have the same audit requirements as offer applications
              event_applications = Decidim::Volunteering::Events::EventApplication.where(user: current_user)
              event_applications.find_each do |application|
                event = application.event
                if application.respond_to?(:event) && event.present?
                  Decidim::Volunteering::Events::VolunteerAccountDeletedMailer.notify_organizer_about_deleted_account(current_user, event, volunteer_name: user_name).deliver_now
                end
                application.destroy!
              end

              # Remove position assignments
              # Positions are used to assign specific roles to volunteers within offers
              position_assignments = Decidim::Volunteering::Offers::OfferApplicationPosition
                                       .joins(:application)
                                       .where(decidim_volunteering_offer_applications: { user: current_user })
              position_assignments.destroy_all

              # Remove tag assignments
              # Tags are used for grouping volunteers within offers
              tag_assignments = Decidim::Volunteering::Offers::OfferApplicationTag
                                  .joins(:offer_application)
                                  .where(decidim_volunteering_offer_applications: { user: current_user })
              tag_assignments.destroy_all

              # Remove task team memberships
              # Users can be members or leaders of task teams
              # Being a leader doesn't prevent removal - the system allows teams without leaders
              task_team_memberships = Decidim::Volunteering::Offers::OfferTaskTeamMember.where(decidim_user_id: current_user.id)
              task_team_memberships.destroy_all

              # Remove registrations to UPCOMING offer events
              # Keep historical registrations (past events) for audit purposes
              # Only remove registrations where the event block hasn't started yet
              upcoming_event_registrations = Decidim::Volunteering::Offers::OfferEventBlockRegistration
                                               .joins(:offer_application, :offer_event_block)
                                               .where(decidim_volunteering_offer_applications: { user: current_user })
                                               .where('decidim_volunteering_offer_event_blocks.start_at > ?', Time.current)
                                               .where(withdrawal_at: nil)

              upcoming_event_registrations.destroy_all

              offer_subscribers = Decidim::Volunteering::Offers::OfferSubscriber.where(user: current_user)
              offer_subscribers.find_each do |subscriber|
                subscriber.offer_subscription&.destroy
                subscriber.destroy
              end

              current_user.additional_data.save!
              current_user.save!
            end

            # Enqueue institution cleanup outside the traceability transaction so that a
            # failed SQL statement inside the transaction cannot prevent the cleanup query
            # from running (PG aborts all subsequent statements in a failed transaction).
            if institution_to_cleanup
              # Delay by a few seconds to ensure the account-deletion transaction is
              # fully visible to the DB before the job reads active_organizers.
              Decidim::Volunteering::Institutions::Admin::CleanupOrphanedInstitutionJob
                .set(wait: 2.seconds)
                .perform_later(institution_to_cleanup.id, current_user.id)
            end
          end
        end

        def check_institution_cleanup_needed
          # Only check institution cleanup for users with organizer role
          unless current_user.organizer?
            Rails.logger.info "User #{current_user.id} is not an organizer, skipping institution cleanup check"
            return nil
          end

          user_additional_data = find_user_additional_data
          unless user_additional_data&.institution
            Rails.logger.info "User #{current_user.id} is an organizer but has no institution, skipping cleanup check"
            return nil
          end

          institution = user_additional_data.institution

          # Check if the user is the last active organizer of the institution
          # We consider an organizer active if they have not been soft-deleted
          remaining_organizers = institution.organizers
                                            .joins(:user)
                                            .where(decidim_users: { deleted_at: nil })
                                            .where.not(decidim_user_id: current_user.id)

          if remaining_organizers.empty?
            Rails.logger.info "User #{current_user.id} is the last active organizer of institution #{institution.id}"
            return institution
          else
            Rails.logger.info "User #{current_user.id} is an organizer but not the last one for institution #{institution.id} (#{remaining_organizers.count} remaining)"
          end

          nil
        end

        def find_user_additional_data
          Decidim::Volunteering::Accounts::UserAdditionalData.find_by(decidim_user_id: current_user.id)
        end
      end
    end
  end
end
