# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      # Query class to find messages for user events context
      class UserMessagesQuery
        attr_reader :current_user, :current_organization

        def initialize(current_user:, current_organization:)
          @current_user = current_user
          @current_organization = current_organization
        end

        # Get messages where current user is a recipient from events they're registered for
        def received_messages
          return Decidim::Volunteering::Messaging::Message.none if user_event_ids.empty?
          
          Decidim::Volunteering::Messaging::Message
            .joins(:message_recipients)
            .where(
              organization: current_organization,
              scope: "event",
              scope_id: user_event_ids,
              message_recipients: { 
                decidim_recipient_id: current_user.id
              }
            )
            .where.not(decidim_sender_id: current_user.id)
            .order(created_at: :desc)
        end

        # Get messages sent by current user in events they're registered for
        def sent_messages
          return Decidim::Volunteering::Messaging::Message.none if user_event_ids.empty?
          
          Decidim::Volunteering::Messaging::Message
            .where(
              organization: current_organization,
              scope: "event",
              scope_id: user_event_ids,
              decidim_sender_id: current_user.id
            )
            .order(created_at: :desc)
        end

        # Count unread messages for current user
        def unread_messages_count
          return 0 if user_event_ids.empty?
          
          Decidim::Volunteering::Messaging::Message
            .joins(:message_recipients)
            .where(
              organization: current_organization,
              scope: "event",
              scope_id: user_event_ids,
              message_recipients: { 
                decidim_recipient_id: current_user.id,
                read_at: nil 
              }
            )
            .where.not(decidim_sender_id: current_user.id)
            .count
        end

        # Find a specific message (either sent by user or received by user)
        def find_message(message_id)
          received_query = received_messages.where(id: message_id)
          sent_query = sent_messages.where(id: message_id)
          
          # Return the message if found in either sent or received
          received_query.first || sent_query.first
        end

        private

        # Get IDs of events user is registered for
        def user_event_ids
          @user_event_ids ||= Decidim::Volunteering::Events::EventApplication
            .where(user: current_user)
            .pluck(:decidim_volunteering_event_id)
        end
      end
    end
  end
end
