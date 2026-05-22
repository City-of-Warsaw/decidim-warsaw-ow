# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class CreateOfferTaskTeam < Decidim::Command
          include Decidim::TranslationsHelper
          include Decidim::Volunteering::Offers::VolunteerLimits

          def initialize(form, offer)
            @form = form
            @offer = offer
          end

          def call
            return broadcast(:invalid) if @form.invalid?

            skipped_count = 0
            assigned_count = 0

            transaction do
              create_task_team!
              skipped_count, assigned_count = create_task_team_members!
            end

            send_notification if assigned_count > 0
            send_leader_assigned_notification if @form.leader.present? && assigned_count > 0

            if skipped_count > 0
              broadcast(:ok_with_skipped, @task_team, skipped_count, assigned_count)
            else
              broadcast(:ok, @task_team)
            end
          end

          private

          def create_task_team!
            @task_team = Decidim::Volunteering::Offers::OfferTaskTeam.new(create_task_team_attributes)
            Decidim.traceability.perform_action!(:create, @task_team, @form.current_user, extra_log_attributes) do
              @task_team.save!
            end
          end

          def create_task_team_members!
            skipped_count = 0
            assigned_count = 0
            
            @form.task_team_members.each do |member|
              # Count current task teams for this user in this offer
              current_teams_count = Decidim::Volunteering::Offers::OfferTaskTeamMember
                .joins(:offer_task_team)
                .where(decidim_user_id: member)
                .where(decidim_volunteering_offer_task_teams: { decidim_volunteering_offer_id: @offer.id })
                .count
              
              if current_teams_count >= MAX_TASK_TEAMS_PER_VOLUNTEER
                Rails.logger.warn "Skipping task team member assignment for user #{member}: max task teams limit (#{MAX_TASK_TEAMS_PER_VOLUNTEER}) reached"
                skipped_count += 1
                next
              end
              
              Decidim::Volunteering::Offers::OfferTaskTeamMember.create!({
                                                                           offer_task_team: @task_team,
                                                                           decidim_user_id: member,
                                                                           leader: member == @form.leader
                                                                         })
              assigned_count += 1
            end
            
            [skipped_count, assigned_count]
          end

          def create_task_team_attributes
            {
              name: @form.name,
              offer:
            }
          end

          def send_notification
            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.offers.task_team_user_added",
              event_class: Decidim::Volunteering::Offers::Admin::Offers::AddUserToOfferTaskTeamEvent,
              resource: @task_team.offer,
              affected_users: @task_team.members.map(&:user),
              extra: {
                task_team_name: @task_team.name,
                offer_title: @task_team.offer.title
              },
              force_send: true
            )
          end

          def send_leader_assigned_notification
            leader = Decidim::User.find(@form.leader)
            
            # Send in-app notification
            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.offers.task_team_leader_assigned",
              event_class: Decidim::Volunteering::Offers::Admin::Offers::AssignTaskTeamLeaderEvent,
              resource: @task_team.offer,
              affected_users: [leader],
              extra: {
                task_team_name: @task_team.name,
                offer_title: @task_team.offer.title
              },
              force_send: true
            )
            
            # Send email notification (this is a mandatory email, cannot be disabled by user)
            Decidim::Volunteering::Offers::Admin::TeamLeaderAssignedMailer
              .send_team_leader_assigned_email(leader, @task_team)
              .deliver_later
          end

          def extra_log_attributes
            {
              offer: {
                id: @offer.id,
                title: @offer.title
              }
            }
          end
        end
      end
    end
  end
end
