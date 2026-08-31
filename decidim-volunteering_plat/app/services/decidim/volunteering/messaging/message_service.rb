# frozen_string_literal: true

module Decidim
  module Volunteering
    module Messaging
      # Service class to handle message creation and delivery
      class MessageService
        # Creates and sends a message to multiple recipients
        #
        # @param sender [Decidim::User] The user sending the message
        # @param recipients [Array<Decidim::User>] Array of users to receive the message
        # @param institutions [Array<Institution>] Array of institutions - all organizers will receive the message
        # @param title [String] Message title (max 500 chars)
        # @param content [String] Message content (max 5000 chars)
        # @param scope [String] Message scope (offer, event, system, general, task_team)
        # @param scope_id [Integer, nil] ID of the scope context (e.g., offer_id for 'offer' scope)
        # @param attributes [Hash] Additional attributes stored as JSONB
        # @param allow_reply [Boolean] Whether recipients can reply
        # @param send_email_notification [Boolean] Whether to send email notifications
        # @return [Decidim::Volunteering::Messaging::Message, nil] Created message or nil if failed
        def self.create_and_send(
          sender:,
          recipients: [],
          institutions: [],
          title:,
          content:,
          scope:,
          scope_id: nil,
          metadata: {},
          allow_reply: true,
          send_email_notification: true
        )

          valid_params_result = valid_params?(sender, recipients, institutions, title, content, scope, scope_id)
          return nil unless valid_params_result

          message = nil
          all_recipients = recipients.respond_to?(:to_a) ? recipients.to_a.dup : (recipients.dup || [])

          ActiveRecord::Base.transaction do
            message = create_message(
              sender: sender,
              title: title,
              content: content,
              scope: scope,
              scope_id: scope_id,
              metadata: metadata,
              allow_reply: allow_reply,
              send_email_notification: send_email_notification
            )

            return nil unless message&.persisted?

            # Add individual recipients
            if recipients.present?
              recipients_array = recipients.respond_to?(:to_a) ? recipients.to_a : recipients
              message.add_recipients(recipients_array)
              all_recipients.concat(recipients_array)
            end

            # Add institution recipients (only institution record, not individual organizers)
            if institutions.present?
              institutions.each do |institution|
                # Add institution as recipient using new architecture
                message.add_institution_recipient(institution)

                # Get organizers for email/notification purposes only (not as recipients in DB)
                institution_organizers = get_institution_organizers(institution)
                all_recipients.concat(institution_organizers) if institution_organizers.present?
              end
            end
          end

          # Send notifications outside of transaction to avoid job serialization issues
          # But first verify the message still exists to prevent deserialization errors
          if message&.persisted? && message.send_email_notification
            Rails.logger.info "[MessageService] Sending email notifications - message.send_email_notification: #{message.send_email_notification}"
            # Reload to ensure message still exists
            begin
              message.reload
              send_email_notifications(message, all_recipients.uniq)
            rescue ActiveRecord::RecordNotFound
              Rails.logger.error(I18n.t("decidim.volunteering.messaging.service.errors.message_not_found_email", id: message.id))
            end
          else
            Rails.logger.info "[MessageService] NOT sending email notifications - send_email_notification: #{message&.send_email_notification}"
          end

          # Send system notifications to all recipients
          if message&.persisted?
            Rails.logger.info "[MessageService] Sending system notifications to #{all_recipients.uniq.count} recipients"
            begin
              message.reload
              send_system_notifications(message, all_recipients.uniq)
            rescue ActiveRecord::RecordNotFound
              Rails.logger.error(I18n.t("decidim.volunteering.messaging.service.errors.message_not_found_system", id: message.id))
            end
          end

          # Log the action
          if message&.persisted?
            begin
              Decidim.traceability.perform_action!(:send, message, sender) do
              end
            rescue StandardError => e
              Rails.logger.error(I18n.t("decidim.volunteering.messaging.service.errors.failed_create_traceability", error: e.message))
              # Continue execution even if traceability fails
            end
          end

          message
        rescue StandardError => e
          Rails.logger.error(I18n.t("decidim.volunteering.messaging.service.errors.failed_create_message", error: e.message))
          nil
        end

        # Marks a message as read by a specific user
        #
        # @param message [Decidim::Volunteering::Messaging::Message] The message to mark as read
        # @param user [Decidim::User] The user marking the message as read
        # @return [Boolean] True if successful, false otherwise
        def self.mark_as_read(message, user)
          return false unless message.recipient?(user)

          message.mark_as_read_by!(user)
        end

        # Sends a reply to an existing message
        #
        # @param original_message [Decidim::Volunteering::Messaging::Message] The message being replied to
        # @param sender [Decidim::User] The user sending the reply
        # @param content [String] Reply content
        # @param allow_reply [Boolean] Whether to allow replies to this reply
        # @param send_email_notification [Boolean] Whether to send email notifications
        # @return [Decidim::Volunteering::Messaging::Message, nil] Created reply message or nil if failed
        def self.send_reply(original_message, sender, content, allow_reply: true, send_email_notification: true)
          return nil unless original_message.allow_reply
          return nil unless original_message.recipient?(sender)

          # Create reply title with Polish prefix "Odp:" and respect character limit
          reply_title = build_reply_title(original_message.title)

          # Create reply message with reference to original
          reply_attributes = {
            original_message_id: original_message.id,
            reply_to: original_message.sender.id
          }

          # Determine recipients based on original sender type
          if original_message.sender_institution.present?
            # If original message was from an institution (organizer),
            # reply should go only to the institution
            recipients = []
            institutions = [original_message.sender_institution]
          else
            # If original message was from individual user (volunteer),
            # reply goes to that individual user
            recipients = [original_message.sender]
            institutions = []
          end

          create_and_send(
            sender: sender,
            recipients: recipients,
            institutions: institutions,
            title: reply_title,
            content: content,
            scope: original_message.scope,
            scope_id: original_message.scope_id,
            metadata: reply_attributes,
            allow_reply: allow_reply,
            send_email_notification: send_email_notification
          )
        end

        private

        def self.valid_params?(sender, recipients, institutions, title, content, scope, scope_id = nil)
          return false if sender.blank?
          return false if recipients.blank? && institutions.blank? # At least one type of recipient required
          return false if title.blank? || title.length > 500
          return false if content.blank? || content.length > 5000
          return false unless Message.scopes.key?(scope)

          # Validate scope_id based on scope type
          case scope
          when "offer", "event", "task_team", "offer_event", "position", "tag"
            return false if scope_id.blank? || scope_id <= 0
          when "system", "general"
            return false if scope_id.present?
          end

          true
        end

        def self.create_message(sender:, title:, content:, scope:, scope_id:, metadata:, allow_reply:, send_email_notification:)
          # Determine sender institution safely
          sender_institution = if sender.respond_to?(:organizer?) && sender.organizer? && sender.respond_to?(:institution)
                                 sender.institution
                               else
                                 nil
                               end

          message = Decidim::Volunteering::Messaging::Message.new(
            sender: sender,
            sender_institution: sender_institution,
            organization: sender.organization,
            title: title,
            content: content,
            scope: scope,
            scope_id: scope_id,
            metadata: metadata,
            allow_reply: allow_reply,
            send_email_notification: send_email_notification
          )

          if message.invalid?
            Rails.logger.error(I18n.t("decidim.volunteering.messaging.service.errors.validation_errors", errors: message.errors.full_messages.inspect))
          end

          message.save!

          message
        rescue StandardError => e
          Rails.logger.error(I18n.t("decidim.volunteering.messaging.service.errors.failed_create_message", error: e.message))
          Rails.logger.error("Backtrace: #{e.backtrace.join("\n")}")
          raise e
        end

        def self.send_email_notifications(message, recipients)
          recipients.each do |recipient|
            next unless should_send_email_to_recipient?(recipient, message)

            # Ensure message is persisted before queuing the job
            if message.persisted?
              # Use deliver_now instead of deliver_later to avoid deserialization issues
              # Or pass the message ID instead of the message object to avoid serialization problems
              MessageMailer.new_message_notification(message.id, recipient.id).deliver_later
            else
              Rails.logger.error(I18n.t("decidim.volunteering.messaging.service.errors.cannot_send_email_unpersisted"))
            end
          end
        rescue StandardError => e
          Rails.logger.error(I18n.t("decidim.volunteering.messaging.service.errors.failed_send_email", error: e.message))
        end

        def self.send_system_notifications(message, recipients)
          return if recipients.empty?

          # Ensure recipients is an array of User objects, similar to task_team.members.map(&:user)
          user_recipients = Array(recipients).compact.select { |recipient| recipient.is_a?(Decidim::User) }
          return if user_recipients.empty?

          Decidim::EventsManager.publish(
            event: "decidim.events.volunteering.messaging.new_message",
            event_class: Decidim::Volunteering::Messaging::NewMessageEvent,
            resource: message,
            affected_users: user_recipients,
            extra: {
              scope: message.scope,
              scope_id: message.scope_id,
              scope_identifier: message.scope_identifier,
              sender_name: message.sender.name
            }
          )
        rescue StandardError => e
          Rails.logger.error(I18n.t("decidim.volunteering.messaging.service.errors.failed_send_system", error: e.message))
        end

        def self.should_send_email_to_recipient?(recipient, message)
          # Check basic requirements
          return false if recipient.email.blank?
          return false unless recipient.confirmed?

          # Determine notification key based on user role
          notification_key = if recipient.admin?
                               # Admins don't receive regular message notifications via this system
                               return false
                             elsif recipient.roles.include?("vplat_partner")
                               :email_wiadomosc_w_o_p_partner
                             elsif recipient.roles.include?("vplat_organizer")
                               :email_wiadomosc_w_o_p_org
                             elsif recipient.roles.include?("vplat_volunteer")
                               :email_wiadomosc_w_o_p
                             else
                               # User without specific role - default to not sending
                               return false
                             end

          # Check user's notification settings (default to true if not set)
          Decidim::Volunteering::NotificationHelper.user_wants_notification?(recipient, notification_key, default_value: true)
        end

        def self.build_reply_title(original_title)
          # Use Polish reply prefix
          reply_prefix = I18n.t("decidim.volunteering.messaging.reply.prefix")
          max_title_length = 500

          # Remove existing reply prefixes to avoid "Odp: Odp: Odp: ..." chains
          clean_title = original_title.gsub(/^(Odp:|Re:)\s*/, '')

          # Calculate available space for original title
          available_length = max_title_length - reply_prefix.length

          # Truncate if necessary
          if clean_title.length > available_length
            truncated_title = clean_title[0, available_length - 3] + "..."
            reply_title = reply_prefix + truncated_title
          else
            reply_title = reply_prefix + clean_title
          end

          reply_title
        end

        def self.get_institution_organizers(institution)
          # Get all organizers (users with organizer role) from the institution
          institution.organizers.includes(:user)
                     .map(&:user)
                     .select { |user| user.organizer? }
        end
      end
    end
  end
end
