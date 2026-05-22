# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class ConfirmTaskTeamLeader < Decidim::Command

        def initialize(task_team, current_user)
          @task_team = task_team
          @current_user = current_user
        end

        def call
          return broadcast(:invalid) if @task_team.leader.user != @current_user

          update_task_team_leader!

          broadcast(:ok, @task_team)
        end

        private

        def update_task_team_leader!
          leader = @task_team.leader
          leader.leader_confirmed_at = Time.zone.now
          transaction do
            leader.save!
          end
        end
      end
    end
  end
end
