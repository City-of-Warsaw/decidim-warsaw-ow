# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        # Command to create global messages across multiple events
        class CreateGlobalMessage < Decidim::Command
          # Initializes the command.
          #
          # form - Form object containing message data
          # current_user - User creating the message
          def initialize(form, current_user)
            @form = form
            @current_user = current_user
          end

          # Creates the messages if valid.
          #
          # Broadcasts :ok if successful, :invalid otherwise.
          def call
            return broadcast(:invalid) unless form.valid?

            created_messages = []
            skipped_events = []

            form.selected_events.each do |event|
              recipient_user_ids = get_recipient_user_ids_for_event(event)
              
              if recipient_user_ids.empty?
                skipped_events << event
                next
              end

              message = create_message_for_event(event)
              if message&.persisted?
                created_messages << message
              end
            end

            if created_messages.empty? && skipped_events.any?
              broadcast(:no_recipients)
            elsif skipped_events.any?
              broadcast(:partial_success, created_messages, skipped_events)
            else
              broadcast(:ok, created_messages)
            end
          rescue StandardError => e
            Rails.logger.error "Error creating global message: #{e.message}"
            broadcast(:invalid)
          end

          private

          attr_reader :form, :current_user

          def create_message_for_event(event)
            # Get recipients for this event
            recipient_user_ids = get_recipient_user_ids_for_event(event)
            recipients = Decidim::User.where(id: recipient_user_ids).to_a
            
            # Use MessageService to create and send the message with notifications
            Decidim::Volunteering::Messaging::MessageService.create_and_send(
              sender: current_user,
              recipients: recipients,
              title: form.title,
              content: form.content,
              scope: "event",
              scope_id: event.id,
              allow_reply: form.allow_reply,
              send_email_notification: form.send_email_notification
            )
          end

          def get_recipient_user_ids_for_event(event)
            case form.recipient_scope
            when 'all_participants'
              event.applications.pluck(:decidim_user_id)
            else
              []
            end
          end
        end
      end
    end
  end
end
