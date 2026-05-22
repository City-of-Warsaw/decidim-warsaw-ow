# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        # Query class to find messages related to events
        class MessagesQuery
          attr_reader :event, :current_user, :current_organization

          def initialize(event:, current_user:, current_organization:)
            @event = event
            @current_user = current_user
            @current_organization = current_organization
          end

          # Get messages where current user is a recipient
          def received_messages
            query = Decidim::Volunteering::Messaging::Message
              .joins(:message_recipients)
              .where(
                organization: current_organization,
                scope: "event",
                message_recipients: { decidim_recipient_id: current_user.id }
              )
            
            # If event is specified, filter by that event, otherwise get all events
            query = query.where(scope_id: event.id) if event
            
            query.order(created_at: :desc)
          end

          # Get messages sent by current user  
          def sent_messages
            query = Decidim::Volunteering::Messaging::Message
              .where(
                organization: current_organization,
                scope: "event",
                sender: current_user
              )
            
            # If event is specified, filter by that event, otherwise get all events
            query = query.where(scope_id: event.id) if event
            
            query.order(created_at: :desc)
          end

          # Find a specific message (either sent by user or received by user)
          def find_message(message_id)
            query_conditions = {
              id: message_id,
              organization: current_organization,
              scope: "event"
            }
            
            # If event is specified, filter by that event
            query_conditions[:scope_id] = event.id if event
            
            # Find message where user is either sender or recipient
            message = Decidim::Volunteering::Messaging::Message
                        .left_joins(:message_recipients)
                        .where(query_conditions)
                        .where(
                          "decidim_volunteering_messages.decidim_sender_id = ? OR decidim_volunteering_message_recipients.decidim_recipient_id = ?",
                          current_user.id, current_user.id
                        )
                        .first

            message
          end
        end
      end
    end
  end
end
