# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class DestroyOfferTaskTeam < Decidim::Command
          include Decidim::TranslationsHelper

          def initialize(offer_task_team, user)
            @offer_task_team = offer_task_team
            @user = user
          end

          def call
            Decidim.traceability.perform_action!(:delete, @offer_task_team, @user, extra_log_attributes) do
              # Capture data needed for notification before destroying anything
              affected_users = @offer_task_team.members.includes(application: :user).map { |member| member.application.user }
              notification_data = {
                task_team_name: @offer_task_team.name,
                offer_title: translated_attribute(@offer_task_team.offer.title),
                offer: @offer_task_team.offer
              }

              # Find events that are only targeted to this task team (no other targeting)
              events_to_remove = @offer_task_team.offer_events.select do |event|
                event.targeted_positions_count == 0 && 
                event.targeted_tags_count == 0 && 
                event.targeted_task_teams_count == 1
              end

              # Send email notifications to registered volunteers before deleting events
              notify_volunteers_about_event_deletion(events_to_remove)

              # Remove these events
              events_to_remove.each(&:destroy!)

              # Remove task team from events that have other targeting groups
              remove_task_team_from_shared_events

              destroy_offer_task_team_assigned_surveys
              destroy_task_team_files

              @offer_task_team.destroy!

              # Send notification AFTER destroying the object, using copied data
              send_notification(affected_users, notification_data)
            end

            broadcast(:ok)
          end

          private

          def destroy_offer_task_team_assigned_surveys
            surveys = surveys_to_delete
            surveys.destroy_all if surveys.any?
          end

          def destroy_task_team_files
            files_to_delete.destroy_all
          end

          def notify_volunteers_about_event_deletion(events_to_remove)
            events_to_remove.each do |event|
              # Get all registered users from all blocks of this event
              registered_users = event.offer_event_blocks.flat_map(&:registered_users).uniq

              # Send email notification to each registered user about offer event deletion
              registered_users.each do |user|
                Decidim::Volunteering::Offers::Admin::OfferEventDeleteMailer
                  .notify_event_deletion(user, event)
                  .deliver_now
              end
            end
          end

          def send_notification(affected_users, notification_data)
            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.offers.task_team_deleted",
              event_class: Decidim::Volunteering::Offers::Admin::Offers::DeleteOfferTaskTeamEvent,
              resource: notification_data[:offer],
              affected_users: affected_users,
              extra: {
                task_team_name: notification_data[:task_team_name]
              },
              force_send: true
            )
          end

          def surveys_to_delete
            Decidim::Volunteering::Offers::OfferSurvey
              .where(offer: @offer_task_team.offer)
              .without_positions
              .assigned_only_to_task_team(@offer_task_team)
          end

          def files_to_delete
            Decidim::Volunteering::Offers::OfferFile.where(offer: @offer_task_team.offer)
                                                    .where("jsonb_array_length(share->'task_team_ids') = 1")
                                                    .where("share->>'share' = 'narrow'")
                                                    .where("share->'task_team_ids' ?| array[:ids]", ids: [@offer_task_team.id.to_s])
          end

          def remove_task_team_from_shared_events
            # Find events that have this task team AND other targeting groups
            shared_events = @offer_task_team.offer_events.select do |event|
              # Event has this task team AND has other targeting (positions, tags, or other task teams)
              event.targeted_task_teams_count > 1 || 
              event.targeted_positions_count > 0 || 
              event.targeted_tags_count > 0
            end

            # Remove the task team association from these shared events
            shared_events.each do |event|
              event.offer_event_task_teams.by_task_team(@offer_task_team).destroy_all
            end
          end

          def extra_log_attributes
            {
              offer: {
                id: @offer_task_team.offer.id,
                title: @offer_task_team.offer.title
              }
            }
          end
        end
      end
    end
  end
end
