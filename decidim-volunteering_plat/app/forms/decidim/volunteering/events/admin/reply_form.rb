# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        # Form object for replying to messages in admin panel for events
        class ReplyForm < Decidim::Form
          mimic :reply

          attribute :content, String
          attribute :allow_reply, Boolean, default: true
          attribute :send_email_notification, Boolean, default: true
          attribute :original_message, Object

          validates :content, presence: true, length: { maximum: 5000 }
          validate :validate_original_message_exists

          def title
            return "" unless original_message

            Decidim::Volunteering::Messaging::MessageService.send(:build_reply_title, original_message.title)
          end

          private

          def validate_original_message_exists
            return if original_message.present?

            errors.add(:original_message, I18n.t("errors.messages.original_message_required",
                                                 default: "Wiadomość oryginalna jest wymagana"))
          end
        end
      end
    end
  end
end
