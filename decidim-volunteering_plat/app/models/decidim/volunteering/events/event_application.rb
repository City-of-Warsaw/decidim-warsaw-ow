# frozen_string_literal: true
module Decidim
  module Volunteering
    module Events
      class EventApplication < ApplicationRecord
        self.table_name = "decidim_volunteering_event_applications"

        include Decidim::Loggable

        # These columns are not used in SQL filters. organization_name and age stay plaintext.
        encrypts :first_name, :last_name, :email, :telephone_number, :amenities

        # Rails `normalizes` would wrap the encrypted type and hide plaintext from extended queries.
        before_validation :normalize_encrypted_personal_data

        ENCRYPTED_PERSONAL_ATTRIBUTES = %i[first_name last_name email telephone_number amenities].freeze

        belongs_to :user, foreign_key: "decidim_user_id", class_name: "Decidim::User"
        belongs_to :event, foreign_key: "decidim_volunteering_event_id", class_name: "Decidim::Volunteering::Event"

        validates :first_name, presence: true
        validates :last_name, presence: true
        validates :email, presence: true, format: { with: /\A[^@\s]+@[^@\s]+\z/ }
        validates :telephone_number, presence: true, if: :organizer?
        validates :organization_name, presence: true, if: :organizer?
        validates :age, presence: true, if: :volunteer?

        def organizer?
          event.recipients.include?("organizer")
        end

        def volunteer?
          event.recipients.include?("volunteer") 
        end

        def self.log_presenter_class_for(_log)
          Decidim::Volunteering::Events::AdminLog::EventApplicationPresenter
        end

        private

        def normalize_encrypted_personal_data
          self.class::ENCRYPTED_PERSONAL_ATTRIBUTES.each do |attribute|
            value = public_send(attribute)
            normalized = Decidim::Volunteering::Accounts::UserAdditionalData.normalize_address_value(value)
            next if normalized == value

            public_send("#{attribute}=", normalized)
          end
        end
      end
    end
  end
end
