# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        # Query class to find messages related to events
        class MessagesQuery
          include Decidim::DiacriticInsensitiveSearch

          attr_reader :event, :current_user, :current_organization

          def initialize(event:, current_user:, current_organization:, filters: {})
            @event = event
            @current_user = current_user
            @current_organization = current_organization
            @filters = (filters || {}).to_h.with_indifferent_access
          end

          # Get messages where current user is a recipient
          def received_messages
            filter_received_by_search(base_received_messages).order(created_at: :desc)
          end

          # Get messages sent by current user
          def sent_messages
            filter_sent_by_search(base_sent_messages).order(created_at: :desc)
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
            Decidim::Volunteering::Messaging::Message
              .left_joins(:message_recipients)
              .where(query_conditions)
              .where(
                "decidim_volunteering_messages.decidim_sender_id = ? OR decidim_volunteering_message_recipients.decidim_recipient_id = ?",
                current_user.id, current_user.id
              )
              .first
          end

          private

          attr_reader :filters

          def base_received_messages
            query = Decidim::Volunteering::Messaging::Message
                      .joins(:message_recipients)
                      .where(
                        organization: current_organization,
                        scope: "event",
                        message_recipients: { decidim_recipient_id: current_user.id }
                      )

            query = query.where(scope_id: event.id) if event

            query
          end

          def base_sent_messages
            query = Decidim::Volunteering::Messaging::Message
                      .where(
                        organization: current_organization,
                        scope: "event",
                        sender: current_user
                      )

            query = query.where(scope_id: event.id) if event

            query
          end

          def filter_received_by_search(query)
            term = self.class.normalize_search_term(@filters[:search])
            return query if term.blank?

            search_conditions = message_text_search_conditions + sender_account_search_conditions
            profile_sql = profile_user_sql("decidim_users.id", @filters[:search])
            search_conditions << profile_sql if profile_sql

            query.left_joins(sender: :additional_data)
                 .where(search_conditions.join(" OR "), term: "%#{term}%")
                 .distinct
          end

          def filter_sent_by_search(query)
            term = self.class.normalize_search_term(@filters[:search])
            return query if term.blank?

            individual_recipient = "decidim_volunteering_message_recipients.decidim_recipient_id IS NOT NULL"
            search_conditions = message_text_search_conditions
            profile_sql = profile_user_sql("decidim_volunteering_message_recipients.decidim_recipient_id", @filters[:search])
            search_conditions << "(#{individual_recipient} AND #{profile_sql})" if profile_sql

            query.left_joins(message_recipients: { recipient: :additional_data })
                 .where(search_conditions.join(" OR "), term: "%#{term}%")
                 .distinct
          end

          def message_text_search_conditions
            [
              diacritic_insensitive_like("decidim_volunteering_messages.title"),
              diacritic_insensitive_like("decidim_volunteering_messages.content")
            ]
          end

          def sender_account_search_conditions
            [
              diacritic_insensitive_like("decidim_users.name"),
              diacritic_insensitive_like("decidim_users.nickname")
            ]
          end

          def profile_user_sql(column, phrase)
            user_ids = Decidim::Volunteering::Accounts::ProfileNameBlindIndex.user_ids_for(phrase)
            return if user_ids.nil?

            Decidim::Volunteering::Accounts::ProfileNameBlindIndex.user_id_sql(column, user_ids)
          end
        end
      end
    end
  end
end
