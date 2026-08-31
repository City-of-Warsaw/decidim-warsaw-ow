# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Query object for retrieving messages in admin panel
        class MessagesQuery
          include Decidim::TranslatableAttributes
          include Decidim::DiacriticInsensitiveSearch

          def initialize(offer:, current_user:, current_organization:, filters: {})
            @offer = offer
            @current_user = current_user
            @current_organization = current_organization
            @filters = (filters || {}).to_h.with_indifferent_access
          end

          # Messages where current user is a recipient (individual or institutional)
          def received_messages
            query = base_offer_messages
                      .joins(:message_recipients)

            # Filter for current user as individual recipient
            individual_condition = "decidim_volunteering_message_recipients.decidim_recipient_id = ?"

            # Filter for messages addressed to the offer's institution (if current user belongs to that institution)
            institutional_condition = if @current_user.organizer? &&
                                         @current_user.institution.present? &&
                                         @current_user.institution.id == @offer.institution.id
                                        "decidim_volunteering_message_recipients.decidim_institution_id = ?"
                                      else
                                        nil
                                      end

            query = if institutional_condition
                      # Show messages addressed to user individually OR to the offer's institution
                      query.where("(#{individual_condition}) OR (#{institutional_condition})",
                                  @current_user.id, @offer.institution.id)
                    else
                      # Show only messages addressed to user individually
                      query.where(individual_condition, @current_user.id)
                    end

            filter_received_by_search(query)
          end

          # Messages sent by current user related to this specific offer
          def sent_messages
            query = base_offer_messages
                      .by_sender(@current_user)

            filter_sent_by_search(query)
          end

          # Find single message with permission check
          def find_message(message_id)
            message = base_offer_messages
                        .includes(message_recipients: { recipient: :additional_data })
                        .find(message_id)

            # Check if user has permission to view this message
            unless can_view_message?(message)
              raise ActionController::RoutingError, "Not Found"
            end

            message
          end

          private

          attr_reader :offer, :current_user, :current_organization, :filters

          def filter_received_by_search(query)
            term = self.class.normalize_search_term(@filters[:search])
            return query if term.blank?

            search_conditions = message_text_search_conditions + sender_name_search_conditions

            query.left_joins(sender: :additional_data)
                 .where(search_conditions.join(" OR "), term: "%#{term}%")
                 .distinct
          end

          def filter_sent_by_search(query)
            term = self.class.normalize_search_term(@filters[:search])
            return query if term.blank?

            individual_recipient = "decidim_volunteering_message_recipients.decidim_recipient_id IS NOT NULL"
            search_conditions = message_text_search_conditions +
                                recipient_name_search_conditions(individual_recipient)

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

          def sender_name_search_conditions
            additional_data_table = "decidim_volunteering_user_additional_data"
            name_conditions = user_name_search_conditions(additional_data_table)
            name_conditions + [
              diacritic_insensitive_like("decidim_users.name"),
              diacritic_insensitive_like("decidim_users.nickname")
            ]
          end

          def recipient_name_search_conditions(individual_recipient_condition)
            additional_data_table = "decidim_volunteering_user_additional_data"
            user_name_search_conditions(additional_data_table, only_when: individual_recipient_condition)
          end

          def user_name_search_conditions(additional_data_table, only_when: nil)
            full_name = "COALESCE(#{additional_data_table}.first_name, '') || ' ' || " \
                        "COALESCE(#{additional_data_table}.last_name, '')"

            conditions = [
              diacritic_insensitive_like("COALESCE(#{additional_data_table}.first_name, '')"),
              diacritic_insensitive_like("COALESCE(#{additional_data_table}.last_name, '')"),
              diacritic_insensitive_like(full_name)
            ]

            return conditions unless only_when

            conditions.map { |condition| "(#{only_when} AND #{condition})" }
          end

          def base_offer_messages
            # Get all potential scope IDs related to this offer
            offer_event_ids = @offer.offer_events.pluck(:id)
            task_team_ids = @offer.task_teams.pluck(:id)
            position_ids = @offer.positions.pluck(:id)
            tag_ids = @offer.offer_tags.pluck(:id)

            # Base query for messages in the context of current offer
            query = Decidim::Volunteering::Messaging::Message
                      .where(decidim_organization_id: @current_organization.id)

            # Build scope conditions using proper parameter binding
            scope_conditions = []
            scope_params = []

            # Always include offer scope
            scope_conditions << "(scope = ? AND scope_id = ?)"
            scope_params += ["offer", @offer.id]

            # Include task_team scope if there are task teams
            unless task_team_ids.empty?
              scope_conditions << "(scope = ? AND scope_id IN (?))"
              scope_params += ["task_team", task_team_ids]
            end

            # Include task_team scope if there are task teams
            unless position_ids.empty?
              scope_conditions << "(scope = ? AND scope_id IN (?))"
              scope_params += ["position", position_ids]
            end

            # Include tag scope if there are task teams
            unless tag_ids.empty?
              scope_conditions << "(scope = ? AND scope_id IN (?))"
              scope_params += ["tag", tag_ids]
            end

            # Include offer_event scope if there are offer events
            unless offer_event_ids.empty?
              scope_conditions << "(scope = ? AND scope_id IN (?))"
              scope_params += ["offer_event", offer_event_ids]
            end

            final_condition = scope_conditions.join(" OR ")
            query.where(final_condition, *scope_params)
          end

          def can_view_message?(message)
            # User can view if they are the sender
            return true if message.sender == @current_user

            # User can view if they belong to the offer's institution and message was sent by that institution
            if @current_user.organizer? &&
               @current_user.institution.present? &&
               @current_user.institution.id == @offer.institution.id &&
               message.sender_institution&.id == @offer.institution.id
              return true
            end

            # User can view if they are a recipient (individual or institutional)
            message.message_recipients.any? do |recipient|
              # Individual recipient
              return true if recipient.decidim_recipient_id == @current_user.id

              # Institutional recipient (only for offer's institution if user belongs to it)
              if @current_user.organizer? &&
                 @current_user.institution.present? &&
                 @current_user.institution.id == @offer.institution.id
                return true if recipient.decidim_institution_id == @offer.institution.id
              end

              false
            end
          end
        end
      end
    end
  end
end
