# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      module UserMessages
        class ValidateReplyPermissions
          def initialize(message:, user:, application:)
            @message = message
            @user = user
            @application = application
          end

          def call
            return false unless valid_inputs?
            return false unless user_can_reply?
            return false unless message_allows_replies?
            return false unless within_offer_scope?

            true
          end

          def validation_errors
            errors = []
            
            unless valid_inputs?
              errors << I18n.t("errors.invalid_inputs", scope: "decidim.volunteering.accounts.user_messages")
            end
            
            unless user_can_reply?
              errors << I18n.t("errors.user_cannot_reply", scope: "decidim.volunteering.accounts.user_messages")
            end
            
            unless message_allows_replies?
              errors << I18n.t("errors.message_no_replies", scope: "decidim.volunteering.accounts.user_messages")
            end
            
            unless within_offer_scope?
              errors << I18n.t("errors.outside_offer_scope", scope: "decidim.volunteering.accounts.user_messages")
            end

            errors
          end

          private

          attr_reader :message, :user, :application

          def valid_inputs?
            message.present? && user.present? && application.present?
          end

          def user_can_reply?
            # User can reply if they are involved in the conversation
            # Either as sender or recipient of the original message
            message.sender == user || message.message_recipients.exists?(recipient: user)
          end

          def message_allows_replies?
            # Check if message type allows replies
            # Some system messages might not allow replies
            return false unless message.allow_reply?
            return false if message.sender.nil? # Anonymous messages can't be replied to
            
            true
          end

          def within_offer_scope?
            # Ensure message is related to the current offer context
            return true unless message.scope.present?

            case message.scope
            when "offer"
              # Direct offer scope - check if scope_id matches current offer
              message.scope_id == application.offer.id
            when "offer_event"
              # Offer event scope - check if the event belongs to current offer
              offer_event = Decidim::Volunteering::Offers::OfferEvent.find_by(id: message.scope_id)
              offer_event&.offer == application.offer
            when "task_team"
              # Task team scope - check if the task team belongs to current offer
              task_team = Decidim::Volunteering::Offers::OfferTaskTeam.find_by(id: message.scope_id)
              
              # Basic scope validation
              return false unless task_team&.offer == application.offer
              
              # Additional validation: ensure user is still a member of the task team
              return false unless task_team.members.exists?(user: user)
              
              # Additional validation: check sender's role consistency for task team messages
              validate_sender_role_consistency(task_team)
            else
              # Allow other message types if they don't have specific scope
              true
            end
          end

          def validate_sender_role_consistency(task_team)
            # For task team messages, validate that the sender's current role allows replies
            sender = message.sender
            
            # Check if this is an institutional message (organizer message)
            if message.sent_by_institution?
              return true
            end
            
            # If sender is no longer in the task team, prevent replies
            sender_membership = task_team.members.find_by(user: sender)
            return false unless sender_membership.present?
            
            # Check if this was a group message (multiple recipients)
            team_member_user_ids = task_team.members.pluck(:decidim_user_id)
            team_member_recipients_count = message.message_recipients
                                                .where(decidim_recipient_id: team_member_user_ids)
                                                .count
            
            # If this was a group message (multiple recipients) but sender is no longer leader,
            # prevent direct replies and redirect to current leader/organizer
            if team_member_recipients_count > 1 && !sender_membership.leader?
              # This was a group message from someone who is no longer a leader
              # Don't allow direct replies to former leader
              return false
            end
            
            true
          end

          def message_was_sent_by_leader?
            # Check if the original message was sent in a leader capacity
            # This can be determined by checking if the sender was addressing team members
            # or if the message was sent to multiple recipients within the task team
            
            return false unless message.scope == "task_team"
            
            task_team = Decidim::Volunteering::Offers::OfferTaskTeam.find_by(id: message.scope_id)
            return false unless task_team
            
            # Check if sender was leader at the time message was sent
            sender_member = task_team.members.find_by(user: message.sender)
            return false unless sender_member
            
            # If message has multiple recipients within the task team, it's likely a leader message
            team_member_user_ids = task_team.members.pluck(:decidim_user_id)
            team_member_recipients = message.message_recipients
                                          .where(decidim_recipient_id: team_member_user_ids)
                                          .count
            
            # A message is considered a leader message if:
            # 1. It was sent to multiple team members (broadcast), OR
            # 2. It was sent by someone who is currently a leader
            # If it's a broadcast message, we need to validate the sender's current leadership status
            team_member_recipients > 1 || sender_member.leader?
          end
        end
      end
    end
  end
end
