# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferEventTaskGroup < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_event_task_groups"

        belongs_to :offer_event, class_name: "Decidim::Volunteering::Offers::OfferEvent", foreign_key: "decidim_volunteering_offer_event_id"
        belongs_to :task_group, class_name: "Decidim::Volunteering::TaskGroup", foreign_key: "decidim_volunteering_task_group_id"

        validates :offer_event, presence: true
        validates :task_group, presence: true
        validates :decidim_volunteering_task_group_id, uniqueness: { scope: :decidim_volunteering_offer_event_id }
        validate :same_offer_validation

        scope :by_offer_event, ->(offer_event) { where(offer_event: offer_event) }
        scope :by_task_group, ->(task_group) { where(task_group: task_group) }

        private

        def same_offer_validation
          return unless offer_event && task_group

          if offer_event.offer.id != task_group.decidim_volunteering_offer_id
            errors.add(:task_group, 'must belong to the same offer as the event')
          end
        end
      end
    end
  end
end
