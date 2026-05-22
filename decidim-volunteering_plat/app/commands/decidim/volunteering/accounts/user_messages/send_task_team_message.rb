# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      module UserMessages
        # Command to send a message to task team members
        class SendTaskTeamMessage < Decidim::Command
          # Initializes the command.
          #
          # form - Form object containing message data
          # task_team - The task team to send message to
          # current_user - User sending the message
          def initialize(form, task_team, current_user)
            @form = form
            @task_team = task_team
            @current_user = current_user
          end

          # Sends the message if valid.
          #
          # Broadcasts :ok if successful, :invalid otherwise.
          def call
            return broadcast(:invalid) unless @form.valid?
            return broadcast(:not_allowed) unless can_send_message?

            # Get recipients
            recipients, institutions = get_recipients_and_institutions

            if recipients.empty? && institutions.empty?
              return broadcast(:invalid)
            end

            # Use MessageService to create and send message with notifications
            @message = Decidim::Volunteering::Messaging::MessageService.create_and_send(
              sender: current_user,
              recipients: recipients,
              institutions: institutions,
              title: form.title,
              content: form.content,
              scope: "task_team",
              scope_id: task_team.id,
              allow_reply: form.allow_reply,
              send_email_notification: true
            )

            if @message&.persisted?
              broadcast(:ok, @message)
            else
              broadcast(:invalid)
            end
          end

          private

          attr_reader :form, :task_team, :current_user, :message

          def can_send_message?
            # Check if current_user is a member of the task team
            is_team_member = task_team.members.exists?(user: current_user)
            
            # Check if this is a message to leader/institution
            is_message_to_leader_or_institution = form.recipient_ids.any? do |id|
              id.start_with?("institution_") || 
              id == task_team.leader&.user&.id.to_s
            end
            
            if is_message_to_leader_or_institution
              # Members (non-leaders, including unconfirmed leaders) can send messages to leader/organizer
              # Check membership directly to include even unconfirmed leaders
              user_membership = task_team.members.find_by(user: current_user)
              is_not_leader = user_membership.nil? || !user_membership.leader?
              can_send = is_team_member && is_not_leader
              
              # Additional validation: ensure leader is still in task team
              if task_team.leader&.user&.id && form.recipient_ids.include?(task_team.leader.user.id.to_s)
                leader_is_member = task_team.members.exists?(user: task_team.leader.user)
                can_send = can_send && leader_is_member
              end
              
              can_send
            else
              # Only leader can send messages to members
              is_leader = task_team.members.exists?(user: current_user, leader: true)
              is_confirmed = task_team.leader&.leader_confirmed_at.present?
              leader_validation = is_leader && is_confirmed
              
              # Additional validation: ensure all recipients are still in task team
              recipients_valid = form.recipient_ids.all? do |recipient_id|
                next true if recipient_id.start_with?("institution_")
                user = Decidim::User.find_by(id: recipient_id.to_i)
                user && task_team.members.exists?(user: user)
              end
              
              leader_validation && recipients_valid
            end
          end

          def get_recipients_and_institutions
            recipients = []
            institutions = []
            
            return [recipients, institutions] if form.recipient_ids.blank?

            form.recipient_ids.each do |recipient_id|
              if recipient_id.start_with?("institution_")
                institution_id = recipient_id.sub("institution_", "").to_i
                institution = Decidim::Volunteering::Institutions::Institution.find_by(id: institution_id)
                institutions << institution if institution
              else
                user = Decidim::User.find_by(id: recipient_id.to_i)
                recipients << user if user
              end
            end

            [recipients, institutions]
          end
        end
      end
    end
  end
end
