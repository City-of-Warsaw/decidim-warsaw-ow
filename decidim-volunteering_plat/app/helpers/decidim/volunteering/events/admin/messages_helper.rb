# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        module MessagesHelper
          # Returns the count of unread messages for the current user in event context
          def unread_messages_count
            return 0 unless defined?(@event) && @event

            Decidim::Volunteering::Messaging::Message
              .joins(:message_recipients)
              .where(
                organization: current_organization,
                scope: "event",
                scope_id: @event.id,
                message_recipients: { 
                  decidim_recipient_id: current_user.id,
                  read_at: nil 
                }
              )
              .count
          end

          # Returns CSS class for message read status
          def message_read_status_class(message)
            return "message--read" if message.sender == current_user

            recipient = message.message_recipients.find_by(decidim_recipient_id: current_user.id)
            recipient&.read_at.present? ? "message--read" : "message--unread"
          end

          # Returns formatted message timestamp
          def message_timestamp(message)
            l(message.created_at, format: :short)
          end

          # Returns truncated message content for list view
          def truncated_message_content(message, length: 100)
            truncate(strip_tags(message.content), length: length)
          end

          # Returns sender display name
          def message_sender_name(message)
            if message.sender_institution.present?
              "#{message.sender.name} (#{message.sender_institution.display_name})"
            else
              message.sender.name
            end
          end

          # Returns whether current user can reply to message
          def can_reply_to_message?(message)
            message.allow_reply? && message.recipient?(current_user) && message.sender != current_user
          end

          # Returns the appropriate icon for message status
          def message_status_icon(message)
            if message.sender == current_user
              icon("mail-send-line", role: "img", "aria-label": t("sent", scope: "decidim.volunteering.events.admin.messages"))
            else
              recipient = message.message_recipients.find_by(decidim_recipient_id: current_user.id)
              if recipient&.read_at.present?
                icon("mail-open-line", role: "img", "aria-label": t("read", scope: "decidim.volunteering.events.admin.messages"))
              else
                icon("mail-line", role: "img", "aria-label": t("unread", scope: "decidim.volunteering.events.admin.messages"))
              end
            end
          end
        end
      end
    end
  end
end
