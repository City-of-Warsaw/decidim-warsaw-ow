# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        # Command to create a new message in the admin panel for events
        class CreateMessage < Decidim::Command
          # Initializes the command.
          #
          # form - Form object containing message data
          # current_user - User creating the message
          # event - The event context for the message
          def initialize(form, current_user, event)
            @form = form
            @current_user = current_user
            @event = event
          end

          # Creates the message if valid.
          #
          # Broadcasts :ok if successful, :invalid otherwise.
          def call
            return broadcast(:invalid) unless form.valid?

            # Check if recipient_ids are provided
            recipient_ids = expand_recipient_ids(event)
            if recipient_ids.empty?
              return broadcast(:no_recipients)
            end

            # Use MessageService to create and send the message with notifications
            @message = create_message_with_service(recipient_ids)
            
            if @message&.persisted?
              broadcast(:ok, @message)
            else
              broadcast(:invalid)
            end
          rescue StandardError => e
            Rails.logger.error "Error creating message: #{e.message}"
            broadcast(:invalid)
          end

          private

          attr_reader :form, :current_user, :event, :message

          def create_message_with_service(recipient_ids)
            # Get recipients objects as array
            recipients = Decidim::User.where(id: recipient_ids).to_a
            
            # Determine scope and scope_id based on context
            scope, scope_id = determine_message_scope

            # Use MessageService to create and send the message
            Decidim::Volunteering::Messaging::MessageService.create_and_send(
              sender: current_user,
              recipients: recipients,
              title: form.title,
              content: form.content,
              scope: scope,
              scope_id: scope_id,
              allow_reply: form.allow_reply,
              send_email_notification: form.send_email_notification
            )
          end
          def expand_recipient_ids(event)
            expanded_ids = []
            
            # If form has recipient_ids (single event mode), use them
            if form.recipient_ids.present? && form.recipient_ids.any?
              form.recipient_ids.each do |recipient_id|
                if recipient_id == 'event_participants'
                  # It's a group - get all event participants
                  user_ids = event.applications.pluck(:decidim_user_id)
                  expanded_ids.concat(user_ids)
                else
                  # It's an individual user ID
                  expanded_ids << recipient_id.to_i
                end
              end
            else
              # Multiple events mode - get all participants of the current event
              user_ids = event.applications.pluck(:decidim_user_id)
              expanded_ids.concat(user_ids)
            end
            
            expanded_ids.uniq
          end

          def determine_message_scope
            if form.scope.present? && form.scope_id.present?
              # Use explicit scope provided in form
              [form.scope, form.scope_id]
            else
              # Default: message scope is the event
              ["event", event.id]
            end
          end
        end
      end
    end
  end
end
