# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferEventBlockRegistration < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_event_block_registrations"

        belongs_to :offer_event_block, class_name: "Decidim::Volunteering::Offers::OfferEventBlock", foreign_key: "decidim_volunteering_offer_event_block_id"
        belongs_to :offer_application, class_name: "Decidim::Volunteering::Offers::OfferApplication", foreign_key: "decidim_volunteering_offer_application_id"
        has_one :user, through: :offer_application

        validates :offer_event_block, presence: true
        validates :offer_application, presence: true
        validates :registered_at, presence: true
        
        validate :registration_allowed, on: :create
        validate :withdrawal_after_registration

        scope :active, -> { where(withdrawal_at: nil) }
        scope :withdrawn, -> { where.not(withdrawal_at: nil) }
        scope :by_offer_application, ->(application) { where(offer_application: application) }
        scope :by_offer_event_block, ->(block) { where(offer_event_block: block) }
        scope :recent, -> { order(registered_at: :desc) }

        before_validation :set_registered_at, on: :create

        def active?
          withdrawal_at.nil?
        end

        def withdrawn?
          withdrawal_at.present?
        end

        def withdraw!
          return false if withdrawn?
          
          update!(withdrawal_at: Time.current)
        end

        def can_withdraw?
          active? && offer_event_block&.registration_open?
        end

        def registration_duration
          return nil unless registered_at
          return Time.current - registered_at if active?
          
          withdrawal_at - registered_at
        end

        private

        def set_registered_at
          self.registered_at ||= Time.current
        end

        def registration_allowed
          return unless offer_event_block && offer_application

          # Check if the user associated with this application can register
          user = offer_application.user
          
          # Skip validation if this is a reactivation of existing registration (not a new record)
          return if persisted? && withdrawal_at_was.present? && withdrawal_at_changed?
          
          unless offer_event_block.can_register?(user)
            errors.add(:base, 'Registration not allowed for this block')
          end
        end

        def withdrawal_after_registration
          return unless registered_at && withdrawal_at

          if withdrawal_at <= registered_at
            errors.add(:withdrawal_at, 'must be after registration time')
          end
        end
      end
    end
  end
end
