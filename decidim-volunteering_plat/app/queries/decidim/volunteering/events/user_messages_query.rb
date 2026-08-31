# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      # Query class to find messages for user events context
      class UserMessagesQuery
        include Decidim::DiacriticInsensitiveSearch

        attr_reader :current_user, :current_organization

        def initialize(current_user:, current_organization:, filters: {})
          @current_user = current_user
          @current_organization = current_organization
          @filters = (filters || {}).to_h.with_indifferent_access
        end

        # Get messages where current user is a recipient from events they're registered for
        def received_messages
          return Decidim::Volunteering::Messaging::Message.none if user_event_ids.empty?

          filter_received_by_search(base_received_messages).order(created_at: :desc)
        end

        # Get messages sent by current user in events they're registered for
        def sent_messages
          return Decidim::Volunteering::Messaging::Message.none if user_event_ids.empty?

          filter_sent_by_search(base_sent_messages).order(created_at: :desc)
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
          return nil if user_event_ids.empty?

          received_query = base_received_messages.where(id: message_id)
          sent_query = base_sent_messages.where(id: message_id)

          received_query.first || sent_query.first
        end

        private

        attr_reader :filters

        def base_received_messages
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
        end

        def base_sent_messages
          Decidim::Volunteering::Messaging::Message
            .where(
              organization: current_organization,
              scope: "event",
              scope_id: user_event_ids,
              decidim_sender_id: current_user.id
            )
        end

        def filter_received_by_search(query)
          term = self.class.normalize_search_term(@filters[:search])
          return query if term.blank?

          query.left_joins(sender: :additional_data)
               .where(message_text_search_conditions.join(" OR "), term: "%#{term}%")
               .distinct
        end

        def filter_sent_by_search(query)
          term = self.class.normalize_search_term(@filters[:search])
          return query if term.blank?

          query.left_joins(message_recipients: { recipient: :additional_data })
               .where(message_text_search_conditions.join(" OR "), term: "%#{term}%")
               .where("decidim_volunteering_message_recipients.decidim_recipient_id IS NOT NULL")
               .distinct
        end

        def message_text_search_conditions
          [
            diacritic_insensitive_like("decidim_volunteering_messages.title"),
            diacritic_insensitive_like("decidim_volunteering_messages.content")
          ]
        end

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
