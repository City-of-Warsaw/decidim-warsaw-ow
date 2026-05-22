# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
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
          def message_sender_name
            t("table.event_organizer", scope: "decidim.volunteering.events.user_messages")
          end

          # Returns whether current user can reply to message
          def can_reply_to_message?(message)
            message.allow_reply? && message.recipient?(current_user) && message.sender != current_user
          end

          # Returns the count of unread messages for the current user
          def unread_user_messages_count
            @unread_user_messages_count ||= begin
              query = Decidim::Volunteering::Events::UserMessagesQuery.new(
                current_user: current_user,
                current_organization: current_organization
              )
              query.unread_messages_count
            end
          end

          # Returns message scope display name with context object
          def message_scope_with_context(message)
            case message.scope
            when "event"
              event = Decidim::Volunteering::Event.find_by(id: message.scope_id)
              if event
                # Get translated title
                event_title = event.title.is_a?(Hash) ? event.title[I18n.locale.to_s] || event.title.values.first : event.title
                context = truncate(event_title.to_s, length: 50)
              else
                context = "N/A"
              end
              "#{I18n.t("decidim.volunteering.messaging.scopes.event")}: #{context}"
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
