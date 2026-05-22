# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class UpdateOfferTaskTeam < Decidim::Command
          include Decidim::TranslationsHelper
          include Decidim::Volunteering::Offers::VolunteerLimits

          def initialize(form, task_team)
            @form = form
            @task_team = task_team
            @offer = task_team.offer
            @current_leader = task_team.leader
            @added_users_notify_list = added_members
            @removed_users_notify_list = removed_members
            @skipped_count = 0
            @assigned_count = 0
          end

          def call
            return broadcast(:invalid) if @form.invalid?

            update_task_team

            send_user_added_notification if @added_users_notify_list.any?
            send_user_removed_notification if @removed_users_notify_list.any?
            send_leader_removed_notification if leader_removed?
            send_leader_assigned_notification if leader_assigned?

            if @skipped_count > 0
              broadcast(:ok_with_skipped, @task_team, @skipped_count, @assigned_count)
            else
              broadcast(:ok, @task_team)
            end
          end

          private

          def added_members
            Decidim::User.where(id: @form.task_team_members - @task_team.members.map(&:decidim_user_id))
          end

          def removed_members
            Decidim::User.where(id: @task_team.members.map(&:decidim_user_id) - @form.task_team_members)
          end

          def update_task_team
            @task_team.assign_attributes(task_team_attributes)
            save_task_team if @task_team.valid?
          end

          def save_task_team
            transaction do
              Decidim.traceability.perform_action!(:update,
                                                   @task_team, @form.current_user,
                                                   extra_log_attributes) do
                update_task_team_members
                @task_team.save!
              end
            end
          end

          def update_task_team_members
            skipped_count = 0
            assigned_count = 0
            
            # Filter out members who would exceed the limit
            valid_members = @form.task_team_members.select do |member_id|
              # Count current task teams for this user in this offer (excluding current team)
              current_teams_count = Decidim::Volunteering::Offers::OfferTaskTeamMember
                .joins(:offer_task_team)
                .where(decidim_user_id: member_id)
                .where(decidim_volunteering_offer_task_teams: { decidim_volunteering_offer_id: @offer.id })
                .where.not(decidim_volunteering_offer_task_team_id: @task_team.id)
                .count
              
              if current_teams_count >= MAX_TASK_TEAMS_PER_VOLUNTEER
                Rails.logger.warn "Skipping task team assignment for user #{member_id}: max task teams limit (#{MAX_TASK_TEAMS_PER_VOLUNTEER}) reached"
                skipped_count += 1
                false
              else
                assigned_count += 1
                true
              end
            end
            
            @skipped_count = skipped_count
            @assigned_count = assigned_count
            
            @task_team.members = valid_members.map { |member| Decidim::Volunteering::Offers::OfferTaskTeamMember.new(task_team_members_attributes(member)) }
          end

          def task_team_attributes
            {
              name: @form.name,
            }
          end

          def task_team_members_attributes(member)
            is_leader = member == @form.leader
            attributes = {
              offer_task_team: @task_team,
              decidim_user_id: member,
              leader: is_leader,
              leader_confirmed_at: nil,
            }
            attributes[:leader_confirmed_at] = @current_leader.leader_confirmed_at if is_leader && @form.leader == @current_leader&.decidim_user_id
            attributes
          end

          def send_user_added_notification
            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.offers.task_team_user_added",
              event_class: Decidim::Volunteering::Offers::Admin::Offers::AddUserToOfferTaskTeamEvent,
              resource: @task_team.offer,
              affected_users: @added_users_notify_list,
              extra: {
                task_team_name: @task_team.name,
                offer_title: @task_team.offer.title
              },
              force_send: true
            )
          end

          def send_user_removed_notification
            Rails.logger.debug "UpdateOfferTaskTeam: Sending removal notification for #{@removed_users_notify_list.count} users"
            Rails.logger.debug "UpdateOfferTaskTeam: Task team name: #{@task_team.name}"
            Rails.logger.debug "UpdateOfferTaskTeam: Offer title: #{translated_attribute(@task_team.offer.title)}"
            
            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.offers.task_team_user_removed",
              event_class: Decidim::Volunteering::Offers::Admin::Offers::RemoveUserFromOfferTaskTeamEvent,
              resource: @task_team.offer,
              affected_users: @removed_users_notify_list,
              extra: {
                task_team_name: @task_team.name,
                offer_title: @task_team.offer.title
              },
              force_send: true
            )
            
            Rails.logger.debug "UpdateOfferTaskTeam: Notification sent successfully"
          end

          def leader_assigned?
            # Check if leader was newly assigned or changed
            new_leader_id = @form.leader
            old_leader_id = @current_leader&.decidim_user_id

            # Leader assigned if:
            # - There was no leader before and now there is one
            # - There was a leader before and now there's a different one
            new_leader_id.present? && new_leader_id != old_leader_id
          end

          def leader_removed?
            # Check if leader was removed
            new_leader_id = @form.leader
            old_leader_id = @current_leader&.decidim_user_id

            # Leader removed if:
            # - There was a leader before and now there is none
            # - There was a leader before and now there's a different one (old leader loses position)
            old_leader_id.present? && (new_leader_id.blank? || new_leader_id != old_leader_id)
          end

          def send_leader_removed_notification
            return unless @current_leader.present?

            former_leader = Decidim::User.find(@current_leader.decidim_user_id)
            
            # Send in-app notification
            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.offers.task_team_leader_removed",
              event_class: Decidim::Volunteering::Offers::Admin::Offers::RemoveTaskTeamLeaderEvent,
              resource: @task_team.offer,
              affected_users: [former_leader],
              extra: {
                task_team_name: @task_team.name,
                offer_title: @task_team.offer.title
              },
              force_send: true
            )
          end

          def send_leader_assigned_notification
            return unless @form.leader.present?

            new_leader = Decidim::User.find(@form.leader)
            
            # Send in-app notification
            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.offers.task_team_leader_assigned",
              event_class: Decidim::Volunteering::Offers::Admin::Offers::AssignTaskTeamLeaderEvent,
              resource: @task_team.offer,
              affected_users: [new_leader],
              extra: {
                task_team_name: @task_team.name,
                offer_title: @task_team.offer.title
              },
              force_send: true
            )
            
            # Send email notification (this is a mandatory email, cannot be disabled by user)
            Decidim::Volunteering::Offers::Admin::TeamLeaderAssignedMailer
              .send_team_leader_assigned_email(new_leader, @task_team)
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
