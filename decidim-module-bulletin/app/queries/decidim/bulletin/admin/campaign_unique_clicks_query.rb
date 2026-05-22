# frozen_string_literal: true

module Decidim
  module Bulletin
    module Admin
      # This class encapsulates the query logic for retrieving unique clicks for a campaign
      class CampaignUniqueClicksQuery < Decidim::Query
        attr_reader :campaign

        def initialize(campaign)
          @campaign = campaign
        end

        def query
          campaign.email_events
                  .where(event_type: "clicked")
                  .select(:subscription_id)
                  .distinct
                  .count
        end
      end
    end
  end
end
