# frozen_string_literal: true

module Decidim
  module Volunteering
    module Messaging
      module UserExtended
        extend ActiveSupport::Concern

        included do
          # Messages sent by the user
          has_many :sent_volunteering_messages,
                   class_name: "Decidim::Volunteering::Messaging::Message",
                   foreign_key: "decidim_sender_id",
                   dependent: :destroy

          # Recipient relationships for messages
          has_many :volunteering_message_recipients,
                   class_name: "Decidim::Volunteering::Messaging::MessageRecipient",
                   foreign_key: "decidim_recipient_id",
                   dependent: :destroy

          # Messages received by the user
          has_many :received_volunteering_messages,
                   through: :volunteering_message_recipients,
                   source: :message
        end

        # Scope for unread messages
        def unread_volunteering_messages(scope: nil, scope_id: nil)
          query = received_volunteering_messages.joins(:message_recipients)
                                                .where(decidim_volunteering_message_recipients: {
                                                  decidim_recipient_id: id,
                                                  read_at: nil
                                                })

          query = query.where(scope: scope) if scope.present?
          query = query.where(scope_id: scope_id) if scope_id.present?
          query
        end

        # Returns the number of unread messages
        def unread_volunteering_messages_count(scope: nil, scope_id: nil)
          recipients_query = volunteering_message_recipients.unread

          if scope.present? || scope_id.present?
            recipients_query = recipients_query.joins(:message)
            recipients_query = recipients_query.where(decidim_volunteering_messages: { scope: scope }) if scope.present?
            recipients_query = recipients_query.where(decidim_volunteering_messages: { scope_id: scope_id }) if scope_id.present?
          end

          recipients_query.count
        end

        # Get messages for specific scope and scope_id
        def messages_for_scope(scope, scope_id = nil)
          query = received_volunteering_messages.where(scope: scope)
          query = query.where(scope_id: scope_id) if scope_id.present?
          query.order(created_at: :desc)
        end

        # Get all messages for user's institution (if user is organizer)
        def institution_messages(scope: nil, scope_id: nil)
          return Decidim::Volunteering::Messaging::Message.none unless organizer? && institution.present?

          # Find all messages where this institution is a recipient
          message_ids = Decidim::Volunteering::Messaging::MessageRecipient
                          .institutional_messages
                          .where(decidim_institution_id: institution.id)
                          .pluck(:decidim_volunteering_message_id)

          query = Decidim::Volunteering::Messaging::Message.where(id: message_ids)
          query = query.where(scope: scope) if scope.present?
          query = query.where(scope_id: scope_id) if scope_id.present?
          query
        end

        # Get unread institution messages count
        def unread_institution_messages_count(scope: nil, scope_id: nil)
          return 0 unless organizer? && institution.present?

          # Count unread institutional messages for this institution
          recipients_query = Decidim::Volunteering::Messaging::MessageRecipient
                               .institutional_messages
                               .where(decidim_institution_id: institution.id)
                               .where(read_at: nil)

          if scope.present? || scope_id.present?
            recipients_query = recipients_query.joins(:message)
            recipients_query = recipients_query.where(decidim_volunteering_messages: { scope: scope }) if scope.present?
            recipients_query = recipients_query.where(decidim_volunteering_messages: { scope_id: scope_id }) if scope_id.present?
          end

          recipients_query.count
        end

        # =================
        # EMAIL NOTIFICATION SETTINGS MANAGEMENT
        # =================

        # Checks if user wants email notifications for messaging
        def wants_messaging_email_notifications?
          # Default to true if no additional_data exists
          return true unless additional_data.present?

          additional_data.wants_messaging_email_notifications?
        end

        # Enables email notifications for messaging
        def enable_messaging_email_notifications!
          # Create additional_data if it doesn't exist
          ensure_additional_data_exists!

          additional_data.update!(messaging_email_notifications_enabled: true)
        end

        # Disables email notifications for messaging
        def disable_messaging_email_notifications!
          # Create additional_data if it doesn't exist
          ensure_additional_data_exists!

          additional_data.update!(messaging_email_notifications_enabled: false)
        end

        private

        def ensure_additional_data_exists!
          return if additional_data.present?

          create_additional_data!(
            organization: organization,
            messaging_email_notifications_enabled: true
          )
        end
      end
    end
  end
end
