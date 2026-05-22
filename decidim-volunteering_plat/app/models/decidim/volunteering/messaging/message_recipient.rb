# frozen_string_literal: true

module Decidim
  module Volunteering
    module Messaging
      # Model representing the relationship between a message and a recipient
      class MessageRecipient < ApplicationRecord
        include Decidim::Traceable
        
        self.table_name = "decidim_volunteering_message_recipients"

        belongs_to :message, 
                   foreign_key: "decidim_volunteering_message_id", 
                   class_name: "Decidim::Volunteering::Messaging::Message"
        
        belongs_to :recipient, 
                   foreign_key: "decidim_recipient_id", 
                   class_name: "Decidim::User",
                   optional: true

        belongs_to :institution,
                   foreign_key: "decidim_institution_id",
                   class_name: "Decidim::Volunteering::Institutions::Institution",
                   optional: true

        validates :sent_at, presence: true
        validate :recipient_or_institution_present

        scope :sent, -> { where.not(sent_at: nil) }
        scope :read, -> { where.not(read_at: nil) }
        scope :unread, -> { where(read_at: nil) }
        scope :recent, -> { order(sent_at: :desc) }
        scope :by_recipient, ->(recipient) { where(decidim_recipient_id: recipient) }
        scope :by_institution, ->(institution) { where(decidim_institution_id: institution) }
        scope :by_message, ->(message) { where(decidim_volunteering_message_id: message) }
        scope :personal_messages, -> { where.not(decidim_recipient_id: nil) }
        scope :institutional_messages, -> { where.not(decidim_institution_id: nil) }

        # Checks if the message has been read
        def read?
          read_at.present?
        end

        # Checks if the message hasn't been read
        def unread?
          read_at.blank?
        end

        # Marks the message as read
        def mark_as_read!
          update!(read_at: Time.current) if read_at.blank?
        end

        # Marks the message as unread
        def mark_as_unread!
          update!(read_at: nil)
        end

        # Returns time elapsed since the message was sent
        def time_since_sent
          Time.current - sent_at
        end

        # Returns time elapsed since the message was read (if read)
        def time_since_read
          return nil unless read?
          
          Time.current - read_at
        end

        # Checks if this is a personal message (sent to specific user)
        def personal_message?
          recipient.present?
        end

        # Checks if this is an institutional message (sent to institution)
        def institutional_message?
          institution.present?
        end

        private

        def recipient_or_institution_present
          if recipient.blank? && institution.blank?
            errors.add(:base, "Either recipient or institution must be present")
          end
          
          if recipient.present? && institution.present?
            errors.add(:base, "Cannot have both recipient and institution - choose one")
          end
        end
      end
    end
  end
end
