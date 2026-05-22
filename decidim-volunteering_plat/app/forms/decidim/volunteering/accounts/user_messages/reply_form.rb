# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      module UserMessages
        # Form for replying to messages
        class ReplyForm < Decidim::Form
          mimic :message

          attribute :content, String
          attribute :send_email_notification, Boolean, default: true
          attribute :original_message, Decidim::Volunteering::Messaging::Message

          validates :content, presence: true, length: { maximum: 5000 }
          validates :original_message, presence: true

          validate :reply_allowed

          private

          def reply_allowed
            return unless original_message

            unless original_message.allow_reply?
              errors.add(:original_message, I18n.t("decidim.volunteering.offers.user_messages.errors.reply_not_allowed"))
            end
          end
        end
      end
    end
  end
end
