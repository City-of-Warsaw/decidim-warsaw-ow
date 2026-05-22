# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      module UserMessages
        # Form for sending messages to task team members
        class TaskTeamMessageForm < Decidim::Form
          mimic :message

          attribute :title, String
          attribute :content, String
          attribute :recipient_ids, Array[String]
          attribute :send_email_notification, Boolean, default: true
          attribute :allow_reply, Boolean, default: true

          validates :title, presence: true, length: { maximum: 200 }
          validates :content, presence: true, length: { maximum: 5000 }
          validates :recipient_ids, presence: true

          validate :valid_recipients

          private

          def valid_recipients
            return unless recipient_ids.present?

            # Filter out empty strings from recipient_ids
            filtered_recipient_ids = recipient_ids.reject(&:blank?)
            
            # Update the attribute with filtered values
            self.recipient_ids = filtered_recipient_ids

            filtered_recipient_ids.each do |recipient_id|
              if recipient_id.match?(/\A\d+\z/) # User ID
                next
              end
              
              if recipient_id.match?(/\Ainstitution_\d+\z/) # Institution ID
                next
              end

              errors.add(:recipient_ids, I18n.t("errors.invalid_recipient", scope: "decidim.volunteering.offers.user_messages"))
            end
          end
        end
      end
    end
  end
end
