# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      class TaskTeamsController < ApplicationController
        helper Decidim::Volunteering::Accounts::SidebarHelper

        helper Decidim::VolunteeringPlat::DataFormattingHelper
        helper Decidim::VolunteeringPlat::IconWithTooltipHelper

        helper_method :application, :task_team, :task_teams, :can?

        before_action :check_leader, only: [:show]

        def index
          enforce_permission_to(:enter, :task_teams, application:)
          @application ||= application
          @task_teams ||= task_teams
        end

        def show
          enforce_permission_to(:enter, :task_team_members, task_team:)
          @task_team = task_team
          @application = application
        end

        def show_leader_confirmation
          enforce_permission_to(:enter, :task_team_leader_confirmation, task_team:)
        end

        def confirm_leader
          enforce_permission_to(:enter, :task_team_leader_confirmation, task_team:)

          Decidim::Volunteering::Offers::ConfirmTaskTeamLeader.call(task_team, current_user) do
            on(:ok) do
              redirect_to decidim_volunteering_accounts.individual_task_team_path(application, task_team)
            end

            on(:invalid) do
              render :show
            end
          end
        end

        private

        def application
          @application ||= Decidim::Volunteering::Offers::OfferApplication.find(params[:application_id])
        end

        def check_leader
          redirect_to decidim_volunteering_accounts.show_leader_confirmation_individual_task_team_path(application, task_team) if task_team.leader&.user == current_user && task_team.leader.leader_confirmed_at.nil?
        end

        def task_team
          @task_team ||= application.offer.task_teams.find(params[:id])
        end

        def task_teams
          @task_teams ||= application.offer.task_teams.includes(:members).where(members: { user: current_user })
        end

        def can?(action, subject, context = {})
          allowed_to?(action, subject, context)
        end
      end
    end
  end
end
