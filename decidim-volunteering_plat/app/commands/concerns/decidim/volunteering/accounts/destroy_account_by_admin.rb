# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      module DestroyAccountByAdmin
        extend ActiveSupport::Concern

        included do
          def destroy_user_account_by_admin!(user, current_user = nil)
            # Store user information for logging before deletion
            user_name = "#{user.additional_data&.first_name} #{user.additional_data&.last_name}".strip
            user_email = user.email
            user_id = user.id
            organization = user.organization

            # Send notification email to user before deleting account
            # This is a mandatory notification that cannot be disabled by user
            if user_email.present?
              Decidim::Volunteering::Accounts::AccountDeletedByAdminMailer
                .notify_user_about_account_deletion(user_email, organization)
                .deliver_now
            end

            user.invalidate_all_sessions!

            user.name = ""
            user.nickname = ""
            user.email = ""
            user.delete_reason = "Konto usunięte przez administratora"
            user.admin = false if user.admin?
            user.deleted_at = Time.current
            user.skip_reconfirmation!
            user.avatar.purge
            user.encrypted_password = ""
            user.current_sign_in_at = nil
            user.current_sign_in_ip = nil
            user.last_sign_in_at = nil
            user.last_sign_in_ip = nil
            user.sign_in_count = 0
            # Remove all roles EXCEPT vplat_volunteer role
            # Preserve vplat_volunteer role so volunteers remain visible in admin volunteer
            # reports/forms (e.g. /admin/volunteers_data) for historical/audit purposes
            user.roles = user.roles.select { |role| role == "vplat_volunteer" }

            user.additional_data.first_name = ""
            user.additional_data.last_name = ""
            user.additional_data.phone_number = ""
            user.additional_data.pesel = ""
            user.additional_data.passport_number = ""
            user.additional_data.residence_card_number = ""
            user.additional_data.street_name = ""
            user.additional_data.building_no = ""
            user.additional_data.apartment_no = ""
            user.additional_data.postal_code = ""
            user.additional_data.city = ""
            user.additional_data.certificates = ""
            user.additional_data.identification_photo.purge
            user.additional_data.volunteering_institution_id = nil

            user.newsletter_notifications = false if user.respond_to?(:newsletter_notifications=)

            # Do NOT destroy applications - preserve them for admin history/audit
            # Instead, update their status to indicate account deletion
            # This matches the behavior of self-deletion (destroy_account.rb)
            offer_applications = Decidim::Volunteering::Offers::OfferApplication.where(user:)
            offer_applications.find_each do |application|
              offer = application.offer
              # Notify organizer only if application was accepted, the institution exists,
              # is not deleted, and still has active organizers (organizer account not deleted)
              if application.application_status == "accepted" &&
                 offer.institution.present? &&
                 !offer.institution.deleted? &&
                 offer.institution.active_organizers.any?
                # Send email notification with the volunteer name captured before data clearing
                Decidim::Volunteering::Offers::VolunteerAccountDeletedMailer.notify_organizer_about_deleted_account(user, offer, volunteer_name: user_name).deliver_now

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
            event_applications = Decidim::Volunteering::Events::EventApplication.where(user:)
            event_applications.find_each do |application|
              event = application.event
              if application.respond_to?(:event) && event.present?
                Decidim::Volunteering::Events::VolunteerAccountDeletedMailer.notify_organizer_about_deleted_account(user, event, volunteer_name: user_name).deliver_now
              end
              application.destroy!
            end

            # Remove position assignments
            # Positions are used to assign specific roles to volunteers within offers
            position_assignments = Decidim::Volunteering::Offers::OfferApplicationPosition
                                     .joins(:application)
                                     .where(decidim_volunteering_offer_applications: { user: })
            position_assignments.destroy_all

            # Remove tag assignments
            # Tags are used for grouping volunteers within offers
            tag_assignments = Decidim::Volunteering::Offers::OfferApplicationTag
                                .joins(:offer_application)
                                .where(decidim_volunteering_offer_applications: { user: })
            tag_assignments.destroy_all

            # Remove task team memberships
            # Users can be members or leaders of task teams
            # Being a leader doesn't prevent removal - the system allows teams without leaders
            task_team_memberships = Decidim::Volunteering::Offers::OfferTaskTeamMember.where(decidim_user_id: user.id)
            task_team_memberships.destroy_all

            # Remove registrations to UPCOMING offer events
            # Keep historical registrations (past events) for audit purposes
            # Only remove registrations where the event block hasn't started yet
            upcoming_event_registrations = Decidim::Volunteering::Offers::OfferEventBlockRegistration
                                             .joins(:offer_application, :offer_event_block)
                                             .where(decidim_volunteering_offer_applications: { user: })
                                             .where('decidim_volunteering_offer_event_blocks.start_at > ?', Time.current)
                                             .where(withdrawal_at: nil)

            upcoming_event_registrations.destroy_all

            offer_subscribers = Decidim::Volunteering::Offers::OfferSubscriber.where(user:)
            offer_subscribers.find_each do |subscriber|
              subscriber.offer_subscription&.destroy
              subscriber.destroy
            end

            institution = user.additional_data&.institution
            if institution.present?
              remaining_organizers = institution.organizers.where.not(id: user.additional_data.id)
              institution.destroy if remaining_organizers.empty?
            end

            user.additional_data.save!
            user.save!

            # Log the admin action if current_user is provided
            if current_user.present?
              Decidim.traceability.perform_action!(
                :delete,
                user,
                current_user,
                {
                  resource_title: user_name.present? ? user_name : user_email,
                  resource_url: "",
                  email: user_email,
                  user_id: user_id
                }
              )
            end
          end
        end
      end
    end
  end
end
