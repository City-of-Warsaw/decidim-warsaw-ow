# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module TaskTeams
        module Admin
          class RemoveTaskTeamAssignment < Command

            def initialize(task_team, task_team_member, user)
              @task_team = task_team
              @offer = @task_team.offer
              @task_team_member = task_team_member
              @user = user
            end

            def call
              transaction do
                remove_assignment
                notify_user
              end

              broadcast(:ok)
            end

            private

            def remove_assignment
              @task_team_member.destroy!
            end

            def notify_user
              Decidim::EventsManager.publish(
                event: "decidim.events.volunteering.offers.task_team_user_removed",
                event_class: Decidim::Volunteering::Offers::Admin::Offers::RemoveUserFromOfferTaskTeamEvent,
                resource: @offer,
                affected_users: [@task_team_member.user],
                force_send: true,
                extra: {
                  task_team_name: @task_team.name,
                  offer_title: @task_team.offer.title
                }
              )
            end
          end
        end
      end
    end
  end
end
