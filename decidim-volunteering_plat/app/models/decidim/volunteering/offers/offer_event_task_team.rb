# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferEventTaskTeam < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_event_task_teams"

        belongs_to :offer_event, class_name: "Decidim::Volunteering::Offers::OfferEvent", foreign_key: "decidim_volunteering_offer_event_id"
        belongs_to :task_team, class_name: "Decidim::Volunteering::Offers::OfferTaskTeam", foreign_key: "decidim_volunteering_offer_task_team_id"

        validates :offer_event, presence: true
        validates :task_team, presence: true
        validates :decidim_volunteering_offer_task_team_id, uniqueness: { scope: :decidim_volunteering_offer_event_id }
        validate :same_offer_validation

        scope :by_offer_event, ->(offer_event) { where(offer_event: offer_event) }
        scope :by_task_team, ->(task_team) { where(task_team: task_team) }

        private

        def same_offer_validation
          return unless offer_event && task_team

          if offer_event.offer.id != task_team.decidim_volunteering_offer_id
            errors.add(:task_team, 'must belong to the same offer as the event')
          end
        end
      end
    end
  end
end
