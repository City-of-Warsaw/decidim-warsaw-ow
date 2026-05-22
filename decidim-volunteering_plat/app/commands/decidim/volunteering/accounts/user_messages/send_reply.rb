# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      module UserMessages
        # Command to send a reply to a message
        class SendReply < Decidim::Command
          # Initializes the command.
          #
          # form - Form object containing reply data
          # original_message - The message being replied to
          # current_user - User sending the reply
          def initialize(form, original_message, current_user)
            @form = form
            @original_message = original_message
            @current_user = current_user
          end

          # Sends the reply if valid.
          #
          # Broadcasts :ok if successful, :invalid otherwise.
          def call
            return broadcast(:invalid) if form.invalid?
            
            # Check if reply is allowed and get specific rejection reason
            reply_check_result = check_reply_permissions
            return broadcast(reply_check_result[:status], reply_check_result[:reason]) unless reply_check_result[:allowed]

            create_reply_message

            if reply_message&.persisted?
              broadcast(:ok, reply_message)
            else
              broadcast(:invalid)
            end
          end

          private

          attr_reader :form, :original_message, :current_user, :reply_message

          def check_reply_permissions
            # Basic checks first
            unless original_message.allow_reply?
              return { allowed: false, status: :not_allowed, reason: :reply_not_allowed }
            end
            
            unless original_message.recipient?(current_user)
              return { allowed: false, status: :not_allowed, reason: :not_recipient }
            end
            
            if original_message.sender == current_user
              return { allowed: false, status: :not_allowed, reason: :cannot_reply_to_self }
            end
            
            # Task team specific checks
            if original_message.task_team?
              task_team_result = check_task_team_reply_permissions
              return task_team_result unless task_team_result[:allowed]
            end
            
            { allowed: true }
          end
          
          def check_task_team_reply_permissions
            task_team = original_message.task_team
            
            # Check if replier is currently a member of the task team
            unless task_team.members.exists?(user: current_user)
              return { allowed: false, status: :not_allowed, reason: :not_team_member }
            end
            
            # Special case: Messages from institution (organizer)
            if original_message.sent_by_institution?
              # Check if current user has leader role (regardless of confirmation status)
              current_user_membership = task_team.members.find_by(user: current_user)
              is_current_leader = current_user_membership&.leader?
              
              if is_current_leader
                # Leader (even unconfirmed) cannot reply to organizer messages
                return { allowed: false, status: :leader_cannot_reply_to_organizer, reason: :leader_cannot_reply_to_organizer }
              end
              
              # For regular volunteers: If there is currently a leader in the team, volunteers should not reply to organizer messages
              # They should communicate through the leader instead
              current_leader = task_team.leader
              if current_leader.present? && current_leader.leader_confirmed_at.present?
                return { allowed: false, status: :leader_available, reason: :should_contact_leader }
              else
                # No leader available, volunteers can communicate with organizer
                return { allowed: true }
              end
            end
            
            # Check if original sender is still in the team
            sender_membership = task_team.members.find_by(user: original_message.sender)
            
            # If sender is not in the team anymore, block all replies
            unless sender_membership.present?
              return { allowed: false, status: :not_allowed, reason: :sender_not_in_team }
            end
            
            # Check who is replying
            current_user_membership = task_team.members.find_by(user: current_user)
            unless current_user_membership.present?
              return { allowed: false, status: :not_allowed, reason: :user_not_in_team }
            end
            
            # Special case: Check if current user was a leader but is no longer a leader
            # Case 1: Former leader trying to reply to a message they sent (broadcast to volunteers)
            # Case 2: Former leader trying to reply to a message they received (from a volunteer)
            if !current_user_membership.leader?
              # Case 1: Former leader trying to reply to their own broadcast message
              if original_message.sender == current_user
                # Check if this was a broadcast message (sent to multiple team members)
                team_member_user_ids = task_team.members.pluck(:decidim_user_id)
                team_member_recipients_count = original_message.message_recipients
                                                             .where(decidim_recipient_id: team_member_user_ids)
                                                             .count
                
                # If current user sent a broadcast message but is no longer a leader, block replies to that message
                if team_member_recipients_count > 1
                  return { allowed: false, status: :former_leader_replying, reason: :former_leader_cannot_reply }
                end
              # Case 2: Former leader trying to reply to a message from a volunteer
              # (volunteer sent message to leader, now leader is not a leader anymore)
              elsif !sender_membership.leader?
                # The original sender (volunteer) sent message to current user (who was a leader)
                # Now current user is no longer a leader, so they cannot reply
                return { allowed: false, status: :former_leader_replying, reason: :former_leader_cannot_reply }
              end
            end
            
            # If current user is a leader, they can always reply to team members
            if current_user_membership.leader?
              return { allowed: true }
            end
            
            # If current user is a volunteer, they can only reply to messages from current leaders
            unless sender_membership.leader?
              return { allowed: false, status: :leader_removed, reason: :former_leader_message }
            end
            
            { allowed: true }
          end

          def create_reply_message
            # Use MessageService.send_reply for proper notification handling
            @reply_message = Decidim::Volunteering::Messaging::MessageService.send_reply(
              original_message,
              current_user,
              form.content,
              allow_reply: true,
              send_email_notification: form.send_email_notification
            )
          end
        end
      end
    end
  end
end
