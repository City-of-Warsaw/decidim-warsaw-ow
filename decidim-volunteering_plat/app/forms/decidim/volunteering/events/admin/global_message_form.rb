# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        # Form object for creating global messages across multiple events
        class GlobalMessageForm < Decidim::Form
          mimic :global_message

          attribute :title, String
          attribute :content, String
          attribute :event_ids, Array[String]
          attribute :recipient_scope, String
          attribute :allow_reply, Boolean, default: true
          attribute :send_email_notification, Boolean, default: true

          validates :title, presence: true, length: { maximum: 500 }
          validates :content, presence: true, length: { maximum: 5000 }
          validates :event_ids, presence: true
          validates :recipient_scope, presence: true, inclusion: { in: %w[all_participants] }

          def map_model(model)
            self.title = model.title if model.respond_to?(:title)
            self.content = model.content if model.respond_to?(:content)
            self.allow_reply = model.allow_reply if model.respond_to?(:allow_reply)
            self.send_email_notification = model.send_email_notification if model.respond_to?(:send_email_notification)
          end

          def selected_events
            return [] if event_ids.blank?

            Decidim::Volunteering::Event.where(id: event_ids.reject(&:blank?))
          end

          def total_recipients_count
            return 0 if selected_events.empty?

            case recipient_scope
            when 'all_participants'
              selected_events.joins(:applications).count
            else
              0
            end
          end

          private

          def validate_events_exist
            return if event_ids.blank?

            clean_event_ids = event_ids.reject(&:blank?)
            return if clean_event_ids.empty?

            existing_count = Decidim::Volunteering::Event.where(id: clean_event_ids).count

            unless existing_count == clean_event_ids.count
              errors.add(:event_ids, I18n.t("errors.messages.invalid_events",
                                            default: "Niektóre wybrane wydarzenia są nieprawidłowe"))
            end
          end
        end
      end
    end
  end
end
