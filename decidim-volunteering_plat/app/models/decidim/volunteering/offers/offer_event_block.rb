# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferEventBlock < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_event_blocks"

        include Decidim::TranslatableResource

        belongs_to :offer_event, class_name: "Decidim::Volunteering::Offers::OfferEvent", foreign_key: "decidim_volunteering_offer_event_id"

        has_many :offer_event_block_registrations, dependent: :destroy, class_name: "Decidim::Volunteering::Offers::OfferEventBlockRegistration", foreign_key: "decidim_volunteering_offer_event_block_id"
        has_many :registered_users, through: :offer_event_block_registrations, source: :user
        has_many :active_registrations, -> { where(withdrawal_at: nil) }, class_name: "Decidim::Volunteering::Offers::OfferEventBlockRegistration", foreign_key: "decidim_volunteering_offer_event_block_id"

        translatable_fields :title

        validates :offer_event, presence: true
        validates :start_at, :end_at, :capacity, presence: true
        validates :capacity, numericality: { greater_than: 0 }
        validate :end_time_after_start_time
        validate :virtual_block_rules

        scope :virtual, -> { where(virtual_block: true) }
        scope :user_defined, -> { where(virtual_block: false) }
        scope :by_offer_event, ->(offer_event) { where(offer_event: offer_event) }

        def virtual?
          virtual_block?
        end

        def user_defined?
          !virtual_block?
        end

        def available_capacity
          capacity - active_registrations.count
        end

        def full?
          available_capacity <= 0
        end

        def registration_open?
          offer_event&.open_for_registration?
        end

        def can_register?(user)
          return false unless registration_open?
          return false if full?
          return false if user_registered?(user)
          return false if block_already_started?
          
          # Check if user's application status is allowed for this event
          offer_event.can_user_register?(user)
        end

        def user_registered?(user)
          # Check by user through application, not directly by user_id
          application = offer_event.offer.applications.find_by(user: user)
          return false unless application
          
          offer_event_block_registrations.joins(:offer_application).where(
            decidim_volunteering_offer_applications: { decidim_user_id: user.id }
          ).where(withdrawal_at: nil).exists?
        end

        def registered_users_count
          active_registrations.count
        end

        def withdrawn_users_count
          offer_event_block_registrations.where.not(withdrawal_at: nil).count
        end

        def total_registrations_count
          offer_event_block_registrations.count
        end

        def capacity_percentage
          return 0 if capacity.zero?
          
          (registered_users_count.to_f / capacity * 100).round(1)
        end

        def time_duration
          return nil unless start_at && end_at
          
          ((end_at - start_at) / 1.hour).round(1)
        end

        def overlaps_with?(other_block)
          return false unless other_block.is_a?(self.class)
          return false unless start_at && end_at && other_block.start_at && other_block.end_at
          
          start_at < other_block.end_at && end_at > other_block.start_at
        end

        def started?
          block_already_started?
        end

        def finished?
          end_at && Time.current >= end_at
        end

        def in_progress?
          started? && !finished?
        end

        private

        def end_time_after_start_time
          return unless start_at && end_at

          errors.add(:end_at, 'must be after start time') if end_at <= start_at
        end

        def virtual_block_rules
          return unless virtual_block?

          # Virtual blocks should only exist for events with blocks disabled
          if offer_event&.has_blocks?
            errors.add(:virtual_block, 'cannot be true for events with blocks enabled')
          end

          # Only one virtual block per event without blocks
          existing_virtual_blocks = offer_event&.offer_event_blocks&.virtual&.where&.not(id: id)
          if existing_virtual_blocks&.exists?
            errors.add(:virtual_block, 'only one virtual block allowed per event')
          end
        end

        def block_already_started?
          start_at && Time.current >= start_at
        end
      end
    end
  end
end
