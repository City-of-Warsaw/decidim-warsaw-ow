# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Command to create a new message in the admin panel
        class CreateMessage < Decidim::Command
          # Initializes the command.
          #
          # form - Form object containing message data
          # current_user - User creating the message
          # offer - The offer context for the message
          def initialize(form, current_user, offer)
            @form = form
            @current_user = current_user
            @offer = offer
          end

          # Creates the message if valid.
          #
          # Broadcasts :ok if successful, :invalid otherwise.
          def call
            return broadcast(:invalid) unless form.valid?

            # Check if recipient_ids are provided
            recipient_ids = expand_recipient_ids(offer)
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

          attr_reader :form, :current_user, :offer, :message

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

          def expand_recipient_ids(offer)
            expanded_ids = []
            
            form.recipient_ids.each do |recipient_id|
              if recipient_id.start_with?('status_')
                # It's a group - extract status name and get all users with that status
                status = recipient_id.sub('status_', '')
                user_ids = offer.applications
                                .where(application_status: status)
                                .pluck(:decidim_user_id)
                expanded_ids.concat(user_ids)
              else
                # It's an individual user ID
                expanded_ids << recipient_id.to_i
              end
            end
            
            expanded_ids.uniq
          end

          def determine_message_scope
            if form.scope.present? && form.scope_id.present?
              # Use explicit scope provided in form
              [form.scope, form.scope_id]
            else
              # Default: message scope is the offer
              ["offer", offer.id]
            end
          end
        end
      end
    end
  end
end
