# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module UserMessages
        # Command to send a reply to an existing message
        class SendReply < Decidim::Command
          # Public: Initializes the command.
          #
          # form - The reply form object
          # original_message - The message being replied to
          # current_user - The user sending the reply
          def initialize(form, original_message, current_user)
            @form = form
            @original_message = original_message
            @current_user = current_user
          end

          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid.
          # - :invalid if the form or reply conditions aren't valid.
          # - :not_allowed if user cannot reply to this message.
          #
          # Returns nothing.
          def call
            return broadcast(:not_allowed) unless can_reply?
            return broadcast(:invalid) unless form.valid?

            send_reply!

            if @reply_message&.persisted?
              broadcast(:ok, @reply_message)
            else
              broadcast(:invalid)
            end
          end

          private

          attr_reader :form, :original_message, :current_user

          def can_reply?
            original_message.allow_reply? && 
            original_message.recipient?(current_user) && 
            original_message.sender != current_user
          end

          def send_reply!
            @reply_message = Decidim::Volunteering::Messaging::MessageService.send_reply(
              original_message,
              current_user,
              form.content,
              allow_reply: true, # Organizer, Partner and Admin can always reply
              send_email_notification: form.send_email_notification
            )
          end
        end
      end
    end
  end
end
