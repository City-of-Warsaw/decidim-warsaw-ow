# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        # A command to remove a coordinator from an institution
        class RemoveCoordinator < Decidim::Command
          # Public: Initializes the command.
          #
          # institution - The institution from which to remove the coordinator
          # user - The user to remove as coordinator
          # current_user - The user performing the action
          def initialize(institution, user, current_user)
            @institution = institution
            @user = user
            @current_user = current_user
          end

          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid and the institution still has other coordinators
          # - :ok_with_institution_deletion when valid and the institution was soft-deleted
          #   because the removed coordinator was the last one
          # - :invalid when the user is not found or not a coordinator
          #
          # Returns nothing.
          def call
            return broadcast(:invalid) unless user_valid?
            return broadcast(:invalid) unless user_is_coordinator?

            @institution_destroyed = false

            transaction do
              remove_coordinator_relationship
              remove_organizer_role
              create_traceability_record
              destroy_institution_if_orphaned
            end

            if @institution_destroyed
              broadcast(:ok_with_institution_deletion)
            else
              broadcast(:ok)
            end
          rescue StandardError => e
            Rails.logger.error "Error removing coordinator: #{e.message}"
            broadcast(:invalid)
          end

          private

          attr_reader :institution, :user, :current_user

          def user_valid?
            user.present? && user.is_a?(Decidim::User)
          end

          def user_is_coordinator?
            # Check if user has the organizer role
            unless user.roles.include?("vplat_organizer")
              Rails.logger.error "User #{user.id} does not have vplat_organizer role. Roles: #{user.roles}"
              return false
            end

            # Check if user has additional_data and it's associated with this institution
            user_additional_data = user.additional_data
            unless user_additional_data.present?
              Rails.logger.error "User #{user.id} has no additional_data"
              return false
            end

            unless institution.present?
              Rails.logger.error "Institution is nil in user_is_coordinator? check"
              return false
            end

            # Compare by ID to avoid potential object comparison issues
            result = user_additional_data.volunteering_institution_id == institution.id
            Rails.logger.info "Coordinator check for user #{user.id}: user_institution_id=#{user_additional_data.volunteering_institution_id}, institution_id=#{institution.id}, result=#{result}"
            result
          end

          def remove_coordinator_relationship
            user_additional_data = user.additional_data
            if user_additional_data.present? && institution.present? && user_additional_data.volunteering_institution_id == institution.id
              user_additional_data.update!(volunteering_institution_id: nil)

              # Send notification to the detached organizer
              send_detachment_notification
            end
          end

          def remove_organizer_role
            # Remove the vplat_organizer role
            # This is the standard behavior for removing a coordinator
            user.roles.delete("vplat_organizer")
            user.save!
          end

          def destroy_institution_if_orphaned
            return unless institution.present?

            # At this point remove_coordinator_relationship has already cleared
            # volunteering_institution_id for the removed user, so institution.active_organizers
            # reflects the actual remaining organizers.
            return if institution.active_organizers.any?

            Rails.logger.info "RemoveCoordinator: soft-deleting institution #{institution.id} - no organizers remaining"

            DeleteInstitution.call(institution, current_user) do
              on(:ok) do
                @institution_destroyed = true
                Rails.logger.info "RemoveCoordinator: institution #{institution.id} successfully deleted"
              end

              on(:invalid) do |reason|
                Rails.logger.error "RemoveCoordinator: failed to delete institution #{institution.id}: #{reason}"
              end
            end
          end

          def send_detachment_notification
            return unless user.present? && institution.present?

            # Create only system notification without email
            event = Decidim::Volunteering::Institutions::Admin::OrganizerDetachedEvent.new(
              resource: user.organization,
              event_name: "decidim.events.volunteering.institutions.organizer_detached",
              user: user,
              extra: {
                institution_id: institution.id,
                institution_name: institution.name
              }
            )

            Decidim::Notification.create!(
              user: user,
              resource: user.organization,
              event_name: "decidim.events.volunteering.institutions.organizer_detached",
              event_class: "Decidim::Volunteering::Institutions::Admin::OrganizerDetachedEvent",
              extra: {
                institution_id: institution.id,
                institution_name: institution.name
              }
            )
          end

          def create_traceability_record
            Decidim.traceability.perform_action!(
              :remove_coordinator,
              institution,
              current_user,
              extra: {
                removed_user_id: user.id,
                removed_user_name: user.name,
                removed_user_email: user.email
              }
            )
          end
        end
      end
    end
  end
end
