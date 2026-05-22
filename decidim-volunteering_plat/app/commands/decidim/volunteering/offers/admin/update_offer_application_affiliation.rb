module Decidim
  module Volunteering
    module Offers
      module Admin
        class UpdateOfferApplicationAffiliation < Decidim::Command
          include Decidim::TranslationsHelper
          def initialize(application, form)
            @application = application
            @form = form
          end

          def call
            return broadcast(:invalid, @application, @form) if form.invalid?

            update_application

            broadcast(:ok, @application)
          end

          private

          attr_reader :application, :form

          def update_application
            transaction do
              previous_status = application.application_status
              update_application_status
              update_application_positions
              update_application_tags
              update_application_task_teams
              
              # Notify volunteer if status changed
              if previous_status != application.application_status
                notify_volunteer_status_update
              end
            end
          end

          def update_application_status
            Decidim.traceability.update!(application, current_user, application_status: form.status)
          end

          def update_application_positions
            application.positions.destroy_all
            Array(form.position_ids).compact_blank.each do |position_id|
              position = Decidim::Volunteering::Position.find_by(id: position_id, decidim_volunteering_offer_id: application.offer.id)
              application.positions << position if position
            end
          end
          
          def update_application_tags
            application.offer_tags.destroy_all
            Array(form.tag_ids).compact_blank.each do |tag_id|
              tag = Decidim::Volunteering::Offers::OfferTag.find_by(id: tag_id, decidim_volunteering_offer_id: application.offer.id)
              application.offer_tags << tag if tag
            end
          end

          def update_application_task_teams
            # Get current task teams before changes
            current_task_team_ids = Decidim::Volunteering::Offers::OfferTaskTeamMember
              .where(decidim_user_id: application.user.id)
              .joins(:offer_task_team)
              .where(decidim_volunteering_offer_task_teams: { decidim_volunteering_offer_id: application.offer.id })
              .pluck(:decidim_volunteering_offer_task_team_id)

            # New task team IDs from the form
            new_task_team_ids = Array(form.task_team_ids).compact_blank.map(&:to_i)

            # Calculate differences
            added_task_team_ids = new_task_team_ids - current_task_team_ids
            removed_task_team_ids = current_task_team_ids - new_task_team_ids

            Rails.logger.debug "UpdateOfferApplicationAffiliation: Current task teams: #{current_task_team_ids}"
            Rails.logger.debug "UpdateOfferApplicationAffiliation: New task teams: #{new_task_team_ids}"
            Rails.logger.debug "UpdateOfferApplicationAffiliation: Added task teams: #{added_task_team_ids}"
            Rails.logger.debug "UpdateOfferApplicationAffiliation: Removed task teams: #{removed_task_team_ids}"

            # Remove all current memberships
            Decidim::Volunteering::Offers::OfferTaskTeamMember
              .where(decidim_user_id: application.user.id)
              .joins(:offer_task_team)
              .where(decidim_volunteering_offer_task_teams: { decidim_volunteering_offer_id: application.offer.id })
              .destroy_all

            # Add new memberships
            new_task_team_ids.each do |task_team_id|
              @task_team = Decidim::Volunteering::Offers::OfferTaskTeam.find_by(id: task_team_id, decidim_volunteering_offer_id: application.offer.id)
              if @task_team
                Decidim::Volunteering::Offers::OfferTaskTeamMember.create!(
                  decidim_user_id: application.user.id,
                  decidim_volunteering_offer_task_team_id: @task_team.id
                )
              end
            end

            # Send notifications for added users to task teams
            send_task_team_notifications(added_task_team_ids, removed_task_team_ids)
          end

          def send_task_team_notifications(added_task_team_ids, removed_task_team_ids)
            # Send notifications for users added to task teams
            added_task_team_ids.each do |task_team_id|
              task_team = Decidim::Volunteering::Offers::OfferTaskTeam.find_by(id: task_team_id)
              next unless task_team

              Rails.logger.debug "UpdateOfferApplicationAffiliation: Sending add notification for task team: #{task_team.name}"
              
              Decidim::EventsManager.publish(
                event: "decidim.events.volunteering.offers.task_team_user_added",
                event_class: Decidim::Volunteering::Offers::Admin::Offers::AddUserToOfferTaskTeamEvent,
                resource: application.offer,
                affected_users: [application.user],
                extra: {
                  task_team_name: task_team.name,
                  offer_title: application.offer.title
                },
                force_send: true
              )
            end

            # Send notifications for users removed from task teams
            removed_task_team_ids.each do |task_team_id|
              task_team = Decidim::Volunteering::Offers::OfferTaskTeam.find_by(id: task_team_id)
              next unless task_team

              Rails.logger.debug "UpdateOfferApplicationAffiliation: Sending remove notification for task team: #{task_team.name}"
              
              Decidim::EventsManager.publish(
                event: "decidim.events.volunteering.offers.task_team_user_removed",
                event_class: Decidim::Volunteering::Offers::Admin::Offers::RemoveUserFromOfferTaskTeamEvent,
                resource: application.offer,
                affected_users: [application.user],
                extra: {
                  task_team_name: task_team.name,
                  offer_title: application.offer.title
                },
                force_send: true
              )
            end
          end

          # Notify volunteer about application status change
          def notify_volunteer_status_update
            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.offers.volunteer_status_update",
              event_class: Decidim::Volunteering::Offers::Admin::Offers::VolunteerStatusUpdateEvent,
              resource: application,
              affected_users: [application.user],
              extra: {
                offer_id: application.offer.id
              }
            )
          end
        end
      end
    end
  end
end