# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Query class to find messages for user offers context
      class UserMessagesQuery
        include Decidim::DiacriticInsensitiveSearch

        attr_reader :current_user, :current_organization, :offer

        def initialize(current_user:, current_organization:, offer: nil, filters: {})
          @current_user = current_user
          @current_organization = current_organization
          @offer = offer
          @filters = (filters || {}).to_h.with_indifferent_access
        end

        # Get messages where current user is a recipient from offers they're registered for
        def received_messages
          # If offer is specified, return only messages for that offer
          return received_messages_for_offer if offer
          
          return Decidim::Volunteering::Messaging::Message.none if user_offer_scope_ids.empty?
          
          query = Decidim::Volunteering::Messaging::Message
            .joins(:message_recipients)
            .where(
              organization: current_organization,
              scope: ["offer", "offer_event", "task_team", "position", "tag"],
              message_recipients: { 
                decidim_recipient_id: current_user.id
              }
            )
            .where.not(decidim_sender_id: current_user.id)
            .order(created_at: :desc)
          
          conditions, values = build_user_scope_conditions
          return Decidim::Volunteering::Messaging::Message.none if conditions.empty?
          
          query.where(conditions.join(" OR "), *values)
        end

        # Get messages sent by current user in offers they're registered for
        def sent_messages
          # If offer is specified, return only messages for that offer
          return sent_messages_for_offer if offer
          
          return Decidim::Volunteering::Messaging::Message.none if user_offer_scope_ids.empty?
          
          query = Decidim::Volunteering::Messaging::Message
            .where(
              organization: current_organization,
              scope: ["offer", "offer_event", "task_team", "position", "tag"],
              decidim_sender_id: current_user.id
            )
            .order(created_at: :desc)
          
          conditions, values = build_user_scope_conditions
          return Decidim::Volunteering::Messaging::Message.none if conditions.empty?
          
          query.where(conditions.join(" OR "), *values)
        end

        # Count unread messages for current user
        def unread_messages_count
          # If offer is specified, count only messages for that offer
          return unread_messages_count_for_offer if offer
          
          return 0 if user_offer_scope_ids.empty?
          
          query = Decidim::Volunteering::Messaging::Message
            .joins(:message_recipients)
            .where(
              organization: current_organization,
              scope: ["offer", "offer_event", "task_team", "position", "tag"],
              message_recipients: { 
                decidim_recipient_id: current_user.id,
                read_at: nil 
              }
            )
            .where.not(decidim_sender_id: current_user.id)
          
          conditions, values = build_user_scope_conditions
          return 0 if conditions.empty?
          
          query.where(conditions.join(" OR "), *values).count
        end

        # Count unread messages for specific offer
        def unread_messages_count_for_offer
          return 0 unless offer

          query = Decidim::Volunteering::Messaging::Message
            .joins(:message_recipients)
            .where(
              organization: current_organization,
              scope: ["offer", "offer_event", "task_team", "position", "tag"],
              message_recipients: { 
                decidim_recipient_id: current_user.id,
                read_at: nil 
              }
            )
            .where.not(decidim_sender_id: current_user.id)

          conditions, values = build_offer_scope_conditions
          query.where(conditions.join(" OR "), *values).count
        end

        # Get received messages for specific offer
        def received_messages_for_offer
          return Decidim::Volunteering::Messaging::Message.none unless offer

          filter_received_by_search(base_received_messages_for_offer).order(created_at: :desc)
        end

        # Get sent messages for specific offer
        def sent_messages_for_offer
          return Decidim::Volunteering::Messaging::Message.none unless offer

          filter_sent_by_search(base_sent_messages_for_offer).order(created_at: :desc)
        end

        # Get messages for specific offer (if provided)
        def offer_messages
          return Decidim::Volunteering::Messaging::Message.none unless offer

          conditions, values = build_offer_scope_conditions
          received_messages.where(conditions.join(" OR "), *values)
        end

        # Find a specific message (either sent by user or received by user)
        def find_message(message_id)
          received_query = received_messages.where(id: message_id)
          sent_query = sent_messages.where(id: message_id)
          
          # Return the message if found in either sent or received
          received_query.first || sent_query.first
        end

        private

        attr_reader :filters

        def base_received_messages_for_offer
          conditions, values = build_offer_scope_conditions
          return Decidim::Volunteering::Messaging::Message.none if conditions.empty?

          Decidim::Volunteering::Messaging::Message
            .joins(:message_recipients)
            .where(
              organization: current_organization,
              scope: ["offer", "offer_event", "task_team", "position", "tag"],
              message_recipients: {
                decidim_recipient_id: current_user.id
              }
            )
            .where.not(decidim_sender_id: current_user.id)
            .where(conditions.join(" OR "), *values)
        end

        def base_sent_messages_for_offer
          conditions, values = build_offer_scope_conditions
          return Decidim::Volunteering::Messaging::Message.none if conditions.empty?

          Decidim::Volunteering::Messaging::Message
            .where(
              organization: current_organization,
              scope: ["offer", "offer_event", "task_team", "position", "tag"],
              decidim_sender_id: current_user.id
            )
            .where(conditions.join(" OR "), *values)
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

        # Get IDs of offers user has applications for
        def user_offer_ids
          @user_offer_ids ||= Decidim::Volunteering::Offers::OfferApplication
            .where(user: current_user)
            .pluck(:decidim_volunteering_offer_id)
        end

        # Get IDs of offer events related to user's applications
        def user_offer_event_ids
          @user_offer_event_ids ||= begin
            return [] if user_offer_ids.empty?
            
            Decidim::Volunteering::Offers::OfferEvent
              .where(decidim_volunteering_offer_id: user_offer_ids)
              .pluck(:id)
          end
        end

        # Get IDs of task teams related to user's applications
        def user_task_team_ids
          @user_task_team_ids ||= begin
            return [] if user_offer_ids.empty?
            
            Decidim::Volunteering::Offers::OfferTaskTeam
              .joins(:offer)
              .where(decidim_volunteering_offer_id: user_offer_ids)
              .pluck(:id)
          end
        end

        # Get IDs of task teams related to user's applications
        def user_position_ids
          @user_position_ids ||= begin
            return [] if user_offer_ids.empty?

            Decidim::Volunteering::Offers::OfferApplicationPosition
              .joins(application: :offer)
              .where(decidim_volunteering_offer_id: user_offer_ids)
              .pluck(:id)
          end
        end

        # Get IDs of task teams related to user's applications
        def user_tag_ids
          @user_tag_ids ||= begin
            return [] if user_offer_ids.empty?

            Decidim::Volunteering::Offers::OfferApplicationTag
              .joins(offer_application: :offer)
              .where(decidim_volunteering_offer_id: user_offer_ids)
              .pluck(:id)
          end
        end

        # Get all scope IDs user has access to
        def user_offer_scope_ids
          @user_offer_scope_ids ||= user_offer_ids + user_offer_event_ids + user_task_team_ids
        end

        # Build scope conditions for specific offer and its related entities
        def build_offer_scope_conditions
          conditions = []
          values = []
          
          # Always include offer scope
          conditions << "(scope = ? AND scope_id = ?)"
          values += ["offer", offer.id]
          
          offer_event_ids = offer.offer_events.pluck(:id)
          unless offer_event_ids.empty?
            conditions << "(scope = ? AND scope_id IN (?))"
            values += ["offer_event", offer_event_ids]
          end
          
          task_team_ids = offer.task_teams.pluck(:id)
          unless task_team_ids.empty?
            conditions << "(scope = ? AND scope_id IN (?))"
            values += ["task_team", task_team_ids]
          end

          position_ids = offer.positions.pluck(:id)
          unless position_ids.empty?
            conditions << "(scope = ? AND scope_id IN (?))"
            values += ["position", position_ids]
          end

          tag_ids = offer.offer_tags.pluck(:id)
          unless tag_ids.empty?
            conditions << "(scope = ? AND scope_id IN (?))"
            values += ["tag", tag_ids]
          end

          [conditions, values]
        end

        # Build scope conditions for all user's offers and related entities
        def build_user_scope_conditions
          conditions = []
          values = []
          
          unless user_offer_ids.empty?
            conditions << "(scope = ? AND scope_id IN (?))"
            values += ["offer", user_offer_ids]
          end
          
          unless user_offer_event_ids.empty?
            conditions << "(scope = ? AND scope_id IN (?))"
            values += ["offer_event", user_offer_event_ids]
          end
          
          unless user_task_team_ids.empty?
            conditions << "(scope = ? AND scope_id IN (?))"
            values += ["task_team", user_task_team_ids]
          end

          unless user_position_ids.empty?
            conditions << "(scope = ? AND scope_id IN (?))"
            values += ["position", user_position_ids]
          end

          unless user_tag_ids.empty?
            conditions << "(scope = ? AND scope_id IN (?))"
            values += ["tag", user_tag_ids]
          end

          [conditions, values]
        end
      end
    end
  end
end
