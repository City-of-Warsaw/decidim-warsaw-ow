# frozen_string_literal: true

module Decidim
  module RestApi
    # Statistics of one organization for one day. Rows of finished days are frozen:
    # later deletions of records must not change numbers that were already reported.
    class StatisticsSnapshot < ApplicationRecord
      # Counts as of the end of the day.
      STATE_METRICS = %w(
        users_total volunteers_total coordinators_total
        organizers_total organizers_active organizers_with_active_offers
        offers_active offers_published_cumulative
        events_active events_archived offer_events_active offer_events_finished
      ).freeze

      # Records created (or offers first published) during the day.
      INCREMENT_METRICS = %w(
        users_new volunteers_new coordinators_new organizers_new
        offers_new offers_published_new events_new offer_events_new
      ).freeze

      METRICS = (STATE_METRICS + INCREMENT_METRICS).freeze

      belongs_to :organization, class_name: "Decidim::Organization", foreign_key: "decidim_organization_id"

      validates :day, presence: true, uniqueness: { scope: :decidim_organization_id }
    end
  end
end
