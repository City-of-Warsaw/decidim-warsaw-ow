# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Form object for replying to messages in admin panel
        class ReplyForm < Decidim::Form
          mimic :reply

          attribute :content, String
          attribute :send_email_notification, Boolean, default: true
          attribute :allow_reply, Boolean, default: true
          attr_accessor :original_message

          validates :content, presence: true, length: { maximum: 5000 }
          validates :original_message, presence: true
          validate :reply_allowed?

          def title
            return "" unless original_message

            Decidim::Volunteering::Messaging::MessageService.send(:build_reply_title, original_message.title)
          end

          private

          def reply_allowed?
            return unless original_message

            unless original_message.allow_reply?
              errors.add(:base, I18n.t("reply_not_allowed", scope: "decidim.volunteering.offers.admin.messages.errors"))
            end
          end
        end
      end
    end
  end
end
