# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      module UserMessages
        module MessagesHelper
          include ActionView::Helpers::SanitizeHelper
          include ActionView::Helpers::TextHelper
          
          # Returns CSS class for message read status
          def message_read_status_class(message)
            return "message--read" if message.sender == current_user

            recipient = message.message_recipients.find_by(decidim_recipient_id: current_user.id)
            recipient&.read_at.present? ? "message--read" : "message--unread"
          end

          # Returns sender display name
          def message_sender_name(message)
            if message.sender_institution.present?
              t("table.volunteering_organizer", scope: "decidim.volunteering.offers.user_messages")
            else
              message.sender.full_name
            end
          end

          # Returns whether current user can reply to message
          def can_reply_to_message?(message)
            return false unless message.allow_reply?
            return false unless message.recipient?(current_user)
            return false if message.sender == current_user
            
            # Additional checks for task team messages
            if message.task_team?
              task_team = message.task_team
              
              # Check if current user is still a member
              current_user_membership = task_team.members.find_by(application:)
              return false unless current_user_membership
              
              # Check if sender is still in the team
              sender_membership = task_team.members.left_outer_joins(application: :user).find_by(application: { user: message.sender })
              return false unless sender_membership || message.sent_by_institution?
              
              # Messages from institution (organizer)
              if message.sent_by_institution?
                # Block if current user is a leader (even unconfirmed)
                return false if current_user_membership.leader?
                
                # Block if there's a confirmed leader (volunteers should contact leader)
                current_leader = task_team.leader
                return false if current_leader.present? && current_leader.leader_confirmed_at.present?
              else
                # Messages from team members
                if !current_user_membership.leader?
                  # Case 1: Former leader trying to reply to their own broadcast message
                  if message.sender == current_user
                    team_member_user_ids = task_team.members.joins(application: :user).pluck(:decidim_user_id)
                    team_member_recipients_count = message.message_recipients
                                                         .where(decidim_recipient_id: team_member_user_ids)
                                                         .count
                    return false if team_member_recipients_count > 1
                  # Case 2: Sender is not a leader anymore (was a leader, now is not)
                  # Current user is not a leader - so this is volunteer replying to former leader
                  elsif !sender_membership.leader?
                    return false
                  end
                end
              end
            end
            
            true
          end
          
          # Returns the reason why user cannot reply to this message
          def cannot_reply_reason(message)
            return nil if can_reply_to_message?(message)
            return :reply_not_allowed unless message.allow_reply?
            return :not_recipient unless message.recipient?(current_user)
            return :cannot_reply_to_self if message.sender == current_user
            
            if message.task_team?
              task_team = message.task_team
              current_user_membership = task_team.members.find_by(application:)
              
              return :not_team_member unless current_user_membership
              
              sender_membership = task_team.members.joins(application: :user).find_by(application: { user: message.sender })
              
              if message.sent_by_institution?
                return :leader_cannot_reply_to_organizer if current_user_membership.leader?
                
                current_leader = task_team.leader
                return :leader_available if current_leader.present? && current_leader.leader_confirmed_at.present?
              else
                return :sender_not_in_team unless sender_membership
                
                if !current_user_membership.leader?
                  # Case 1: Current user (not a leader) trying to reply to their own broadcast message
                  if message.sender == current_user
                    team_member_user_ids = task_team.members.joins(application: :user).pluck(:decidim_user_id)
                    team_member_recipients_count = message.message_recipients
                                                         .where(decidim_recipient_id: team_member_user_ids)
                                                         .count
                    return :former_leader_cannot_reply if team_member_recipients_count > 1
                  # Case 2: Current user is not a leader and sender is also not a leader
                  # This means sender WAS a leader but is not anymore
                  elsif !sender_membership.leader?
                    return :former_leader_message
                  end
                end
              end
            end
            
            :unknown
          end

          # Returns the count of unread messages for the current user
          def unread_user_messages_count
            @unread_user_messages_count ||= begin
              query = Decidim::Volunteering::Accounts::UserMessagesQuery.new(
                current_user: current_user,
                current_organization: current_organization,
                offer: @offer
              )
              query.unread_messages_count
            end
          end

          # Returns message scope display name with context object
          def message_scope_with_context(message)
            case message.scope
            when "offer"
              offer = Decidim::Volunteering::Offer.find_by(id: message.scope_id)
              if offer
                # Get translated title
                offer_title = offer.title.is_a?(Hash) ? offer.title[I18n.locale.to_s] || offer.title.values.first : offer.title
                context = truncate(offer_title.to_s, length: 50)
              else
                context = "N/A"
              end
              "#{I18n.t("decidim.volunteering.messaging.scopes.offer")}: #{context}"
            when "offer_event"
              event = Decidim::Volunteering::Offers::OfferEvent.find_by(id: message.scope_id)
              if event
                # Get translated title  
                event_title = event.title.is_a?(Hash) ? event.title[I18n.locale.to_s] || event.title.values.first : event.title
                context = truncate(event_title.to_s, length: 50)
              else
                context = "N/A"
              end
              "#{I18n.t("decidim.volunteering.messaging.scopes.offer_event")}: #{context}"
            when "position"
              position = Decidim::Volunteering::Position.find_by(id: message.scope_id)
              if position
                # Get translated name
                position_name = position.title.is_a?(Hash) ? position.title[I18n.locale.to_s] || position.title.values.first : position.title
                context = truncate(position_name.to_s, length: 50)
              else
                context = "N/A"
              end
              "#{I18n.t("decidim.volunteering.messaging.scopes.position")}: #{context}"
            when "task_team"
              task_team = Decidim::Volunteering::Offers::OfferTaskTeam.find_by(id: message.scope_id)
              if task_team
                # Get translated name
                team_name = task_team.name.is_a?(Hash) ? task_team.name[I18n.locale.to_s] || task_team.name.values.first : task_team.name
                context = truncate(team_name.to_s, length: 50)
              else
                context = "N/A"
              end
              "#{I18n.t("decidim.volunteering.messaging.scopes.task_team")}: #{context}"
            when "event"
              I18n.t("decidim.volunteering.messaging.scopes.event")
            when "system"
              I18n.t("decidim.volunteering.messaging.scopes.system")
            when "general"
              I18n.t("decidim.volunteering.messaging.scopes.general")
            else
              message.scope.humanize
            end
          end

          # Returns message scope display name
          def message_scope_display_name(message)
            case message.scope
            when "offer"
              I18n.t("decidim.volunteering.messaging.scopes.offer")
            when "offer_event"
              I18n.t("decidim.volunteering.messaging.scopes.offer_event")
            when "task_team"
              I18n.t("decidim.volunteering.messaging.scopes.task_team")
            when "event"
              I18n.t("decidim.volunteering.messaging.scopes.event")
            when "system"
              I18n.t("decidim.volunteering.messaging.scopes.system")
            when "general"
              I18n.t("decidim.volunteering.messaging.scopes.general")
            else
              message.scope.humanize
            end
          end

          # Returns formatted message timestamp
          def message_timestamp(message)
            l(message.created_at, format: :short)
          end

          # Returns truncated message content for list view
          def truncated_message_content(message, length: 100)
            content = message.content || ""
            # Use Rails sanitizer directly to avoid context issues
            clean_content = Rails::Html::FullSanitizer.new.sanitize(content)
            truncate(clean_content, length: length)
          end

          # Returns the appropriate icon for message status
          def message_status_icon(message)
            if message.read_by?(current_user)
              "mail-open-line"
            else
              "mail-line"
            end
          end
        end
      end
    end
  end
end
