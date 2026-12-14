# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      class Permissions < Decidim::DefaultPermissions
        def permissions
          return permission_action if permission_action.scope != :public

          can_enter_applications?
          can_view_application?
          can_resign_application?
          can_enter_task_teams?
          can_enter_task_team_members?
          can_enter_task_team_leader_confirmation?
          can_message_task_team_members?
          can_message_task_team_leader?
          can_leave_praise?
          can_withdraw_praise?
          can_enter_documents?
          can_enter_positions?
          can_download_document?
          can_register_to_offer_event_block?
          can_enter_surveys?
          can_enter_survey?
          can_enter_calendar?
          can_enter_calendar_event?
          can_submit_survey?

          permission_action
        end

        private

        def can_enter_applications?
          return unless permission_action.action == :enter && permission_action.subject == :user_applications

          toggle_allow(user&.volunteer?)
        end

        def can_view_application?
          return unless permission_action.action == :view && permission_action.subject == :user_application

          return unless application

          toggle_allow(user&.volunteer? && application.decidim_user_id == user.id)
        end

        def can_resign_application?
          return unless permission_action.action == :resign && permission_action.subject == :user_application

          return unless application

          toggle_allow(user&.volunteer? && application.decidim_user_id == user.id)
        end

        def can_enter_documents?
          return unless permission_action.action == :enter && permission_action.subject == :documents

          return unless application&.offer && (%w(accepted resignation rejected).member?(application.application_status) || application&.completed?)

          toggle_allow(user&.volunteer? && application.decidim_user_id == user.id)
        end

        def can_enter_positions?
          return unless permission_action.action == :enter && permission_action.subject == :positions

          return unless application&.offer && (%w(accepted).member?(application.application_status) || application&.completed?)

          toggle_allow(user&.volunteer? && application.decidim_user_id == user.id)
        end

        def can_download_document?
          return unless permission_action.action == :download && permission_action.subject == :documents

          toggle_allow(user&.volunteer? && application.decidim_user_id == user.id)
        end

        def can_enter_calendar?
          return unless permission_action.action == :enter && permission_action.subject == :calendar

          toggle_allow(user&.volunteer? && application&.user == user && application.offer.calendars_enabled?)
        end

        def can_enter_calendar_event?
          return unless permission_action.action == :enter && permission_action.subject == :calendar_event

          return false unless application&.offer && %w(accepted awaiting in_recruitment resignation rejected).member?(application.application_status)

          return false if offer_event_block.blank?

          toggle_allow(user&.volunteer? && application.user == user && offer_event_block.user_registered?(application.user))
        end

        def can_enter_survey?
          return unless permission_action.action == :enter && permission_action.subject == :survey

          toggle_allow(user&.volunteer? && application.user == user && survey.questionnaire.published?)
        end

        def can_enter_surveys?
          return unless permission_action.action == :enter && permission_action.subject == :surveys
          return false unless application&.offer && %w(accepted).member?(application.application_status)

          toggle_allow(user&.volunteer? && application.user == user)
        end

        def can_enter_task_teams?
          return unless permission_action.action == :enter && permission_action.subject == :task_teams

          return false unless application&.offer && (%w(accepted).member?(application.application_status) || application&.completed?)

          is_assigned = application.offer.task_teams.joins(:members).where(members: { user: user }, offer: application.offer).exists?

          toggle_allow(user&.volunteer? && is_assigned)
        end

        def can_enter_task_team_members?
          return unless permission_action.action == :enter && permission_action.subject == :task_team_members

          # Only allow access to confirmed leaders (view with team members list)
          is_confirmed_leader = user&.is_task_team_leader?(task_team) && task_team.leader.leader_confirmed_at.present?
          
          toggle_allow(user&.volunteer? && is_confirmed_leader)
        end

        def can_enter_task_team_leader_confirmation?
          return unless permission_action.action == :enter && permission_action.subject == :task_team_leader_confirmation

          toggle_allow(user&.is_task_team_leader?(task_team) && task_team.leader.leader_confirmed_at.nil?)
        end

        def can_message_task_team_members?
          return unless permission_action.action == :message_task_team_members && permission_action.subject == :task_team

          # Only confirmed leaders who are currently in the task team can send messages to team members
          is_current_member = task_team.members.exists?(user: user)
          is_confirmed_leader = user&.is_task_team_leader?(task_team) && task_team.leader&.leader_confirmed_at.present?
          
          toggle_allow(is_current_member && is_confirmed_leader)
        end

        def can_message_task_team_leader?
          return unless permission_action.action == :message_task_team_leader && permission_action.subject == :task_team

          # Team members who are not leaders (even unconfirmed leaders) and are currently in the task team can send messages to leaders or organizers
          is_current_member = task_team.members.exists?(user: user)
          
          # Check if user has leader role in membership (regardless of confirmation status)
          user_membership = task_team.members.find_by(user: user)
          is_not_leader = user_membership.nil? || !user_membership.leader?
          
          # Additional check: ensure leader is also currently in the task team (if leader exists)
          leader_valid = task_team.leader.nil? || task_team.members.exists?(user: task_team.leader.user)
          
          toggle_allow(user&.volunteer? && is_current_member && is_not_leader && leader_valid)
        end

        def can_leave_praise?
          return unless permission_action.action == :leave_praise && permission_action.subject == :user_application

          allow! if application.application_status == "accepted" && application.offer.organizer_praises.where(user:).blank?
        end

        def can_register_to_offer_event_block?
          return unless [:register, :unregister, :withdraw].include?(permission_action.action) && permission_action.subject == :offer_event_block

          return disallow! unless application.user == user
          return disallow! unless offer_event_id == offer_event_block.decidim_volunteering_offer_event_id

          # For register action, check if registration period is open
          if permission_action.action == :register
            return disallow! unless offer_event_block.registration_open?
          end

          allow!
        end

        def can_submit_survey?
          return unless permission_action.action == :submit && permission_action.subject == :survey

          return disallow! unless application.user == user && survey.questionnaire.published?

          allow! unless survey.questionnaire.responded_by?(user)
        end

        def can_withdraw_praise?
          return unless permission_action.action == :withdraw_praise && permission_action.subject == :user_application

          allow! if application.application_status == "accepted" && application.offer.organizer_praises.where(user:).present?
        end

        def application
          @application ||= context.fetch(:application, nil)
        end

        def offer_event_id
          @offer_event_id ||= context.fetch(:offer_event_id).to_i
        end

        def offer_event
          @offer_event ||= context.fetch(:offer_event, nil)
        end

        def offer_event_block
          @offer_event_block ||= context.fetch(:offer_event_block, nil)
        end

        def survey
          @survey ||= context.fetch(:survey, nil)
        end

        def task_team
          @task_team ||= context.fetch(:task_team, nil)
        end
      end
    end
  end
end
