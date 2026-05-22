# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferEventBlockForm < Decidim::Form
          include TranslatableAttributes
          mimic :offer_event_block

          translatable_attribute :title, String
          attribute :start_at, Decidim::Attributes::TimeWithZone
          attribute :end_at, Decidim::Attributes::TimeWithZone
          attribute :capacity, Integer
          attribute :virtual_block, Boolean, default: false
          attribute :deleted, Boolean, default: false
          attribute :registrations_count, Integer, default: 0

          validates :start_at, :end_at, :capacity, presence: true, unless: :deleted
          validates :capacity, numericality: { greater_than: 0 }, unless: :deleted
          validates :title, translatable_presence: true, unless: :deleted

          validate :end_time_after_start_time, unless: :deleted
          validate :block_dates_not_in_past, unless: :deleted

          def map_model(model)
            self.registrations_count = model.registered_users_count
          end

          def to_param
            return id if id.present?

            "offer-event-block-id-#{SecureRandom.hex(6)}"
          end

          private

          def end_time_after_start_time
            return unless start_at && end_at

            errors.add(:end_at, :block_end_before_block_start) if end_at <= start_at
          end

          def block_dates_not_in_past
            return unless start_at && end_at

            current_time = Time.current

            errors.add(:start_at, :block_start_in_past) if start_at < current_time

            errors.add(:end_at, :block_end_in_past) if end_at < current_time
          end

          def title_presence_in_at_least_one_language
            return unless title.is_a?(Hash)

            has_any_title = title.values.any?(&:present?)

            return if has_any_title

            errors.add(:title, :blank)
          end
        end
      end
    end
  end
end
