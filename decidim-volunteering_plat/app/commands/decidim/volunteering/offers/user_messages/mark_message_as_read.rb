# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module UserMessages
        class MarkMessageAsRead < Decidim::Command
          include Decidim::TranslatableAttributes

          def initialize(message, user)
            @message = message
            @user = user
          end

          def call
            return broadcast(:invalid) unless valid?
            return broadcast(:not_allowed) unless can_mark_as_read?

            begin
              Decidim::Volunteering::Messaging::MessageService.mark_as_read(message, user)
              broadcast(:ok, message)
            rescue => error
              Rails.logger.error "Error marking message as read: #{error.message}"
              broadcast(:invalid, error.message)
            end
          end

          private

          attr_reader :message, :user

          def valid?
            message.present? && user.present?
          end

          def can_mark_as_read?
            # User can mark message as read if they are a recipient
            message.message_recipients.exists?(recipient: user)
          end
        end
      end
    end
  end
end
