# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferEventTag < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_event_tags"

        belongs_to :offer_event, class_name: "Decidim::Volunteering::Offers::OfferEvent", foreign_key: "decidim_volunteering_offer_event_id"
        belongs_to :offer_tag, class_name: "Decidim::Volunteering::Offers::OfferTag", foreign_key: "decidim_volunteering_offer_tag_id"

        validates :offer_event, presence: true
        validates :offer_tag, presence: true
        validates :decidim_volunteering_offer_tag_id, uniqueness: { scope: :decidim_volunteering_offer_event_id }
        validate :same_offer_validation

        scope :by_offer_event, ->(offer_event) { where(offer_event: offer_event) }
        scope :by_offer_tag, ->(offer_tag) { where(offer_tag: offer_tag) }

        private

        def same_offer_validation
          return unless offer_event && offer_tag

          if offer_event.offer.id != offer_tag.decidim_volunteering_offer_id
            errors.add(:offer_tag, 'must belong to the same offer as the event')
          end
        end
      end
    end
  end
end
