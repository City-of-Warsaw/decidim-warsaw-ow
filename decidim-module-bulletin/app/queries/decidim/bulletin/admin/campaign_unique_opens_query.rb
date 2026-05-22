# frozen_string_literal: true

module Decidim
  module Bulletin
    module Admin
      # This class encapsulates the query logic for retrieving unique opens for a campaign
      # It counts both explicit opens (tracking pixel) and implicit opens (link clicks)
      class CampaignUniqueOpensQuery < Decidim::Query
        attr_reader :campaign

        def initialize(campaign)
          @campaign = campaign
        end

        def query
          campaign.email_events
                  .where(event_type: %w(opened clicked))
                  .select(:subscription_id)
                  .distinct
                  .count
        end
      end
    end
  end
end
