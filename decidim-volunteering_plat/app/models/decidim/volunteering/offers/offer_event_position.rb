# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferEventPosition < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_event_positions"

        belongs_to :offer_event, class_name: "Decidim::Volunteering::Offers::OfferEvent", foreign_key: "decidim_volunteering_offer_event_id"
        belongs_to :position, class_name: "Decidim::Volunteering::Position", foreign_key: "decidim_volunteering_offer_position_id"

        validates :offer_event, presence: true
        validates :position, presence: true
        validates :decidim_volunteering_offer_position_id, uniqueness: { scope: :decidim_volunteering_offer_event_id }
        validate :same_offer_validation

        scope :by_offer_event, ->(offer_event) { where(offer_event: offer_event) }
        scope :by_position, ->(position) { where(position: position) }

        private

        def same_offer_validation
          return unless offer_event && position

          if offer_event.offer.id != position.decidim_volunteering_offer_id
            errors.add(:position, 'must belong to the same offer as the event')
          end
        end
      end
    end
  end
end
