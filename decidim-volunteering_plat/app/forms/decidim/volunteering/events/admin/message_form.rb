# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        # Form object for creating and editing messages in admin panel for events
        class MessageForm < Decidim::Form
          mimic :message

          attribute :title, String
          attribute :content, String
          attribute :recipient_ids, Array[String]
          attribute :allow_reply, Boolean, default: true
          attribute :send_email_notification, Boolean, default: true
          attribute :return_to, String
          attribute :tab, String
          attribute :scope, String
          attribute :scope_id, Integer
          attribute :event_ids, Array[String]

          validates :title, presence: true, length: { maximum: 500 }
          validates :content, presence: true, length: { maximum: 5000 }
          validate :validate_recipients_or_events_selected
          validate :validate_recipients_exist

          def map_model(model)
            self.title = model.title
            self.content = model.content
            self.allow_reply = model.allow_reply
            self.send_email_notification = model.send_email_notification
            self.scope = model.scope if model.respond_to?(:scope)
            self.scope_id = model.scope_id if model.respond_to?(:scope_id)
          end

          private

          def validate_recipients_or_events_selected
            # For multiple events messages, check if event_ids are provided  
            if event_ids.present? && !event_ids.all?(&:blank?)
              # Clean up event_ids array (remove empty strings)
              self.event_ids = event_ids.reject(&:blank?)
              return true if event_ids.any?
            end

            # For single event messages, check if recipient_ids are provided
            if recipient_ids.blank? || recipient_ids.all?(&:blank?)
              errors.add(:recipient_ids, I18n.t("errors.messages.recipients_required",
                                                default: "Musisz wybrać co najmniej jednego odbiorcę wiadomości"))
              return false
            end

            # Clean up recipient_ids array (remove empty strings)
            self.recipient_ids = recipient_ids.reject(&:blank?)

            if recipient_ids.empty?
              errors.add(:recipient_ids, I18n.t("errors.messages.recipients_required",
                                                default: "Musisz wybrać co najmniej jednego odbiorcę wiadomości"))
              return false
            end

            true
          end

          def validate_recipients_exist
            # Only validate recipients if we're using recipient_ids (single event mode)
            return unless recipient_ids.present? && recipient_ids.any?

            # Check if all recipient IDs exist as users or are valid group identifiers
            recipient_ids.each do |id|
              # Handle group selections (event_participants format)
              next if id.to_s == 'event_participants'

              # Handle individual user IDs (should be numeric strings)
              id_int = id.to_i
              next if id_int > 0 && Decidim::User.exists?(id: id_int)

              errors.add(:recipient_ids, I18n.t("errors.messages.invalid_recipient",
                                                default: "Jeden z wybranych odbiorców jest nieprawidłowy"))
              break
            end
          end
        end
      end
    end
  end
end
