# frozen_string_literal: true

module Decidim::Bulletin::Admin
  # This class encapsulates the query logic for retrieving link clicks for a campaign
  class CampaignLinkClicksQuery < Decidim::Query
    attr_reader :campaign

    def initialize(campaign)
      @campaign = campaign
    end

    def query
      Decidim::Bulletin::CampaignEmailEvent
        .where(campaign:, event_type: "clicked")
        .group(:link_url)
        .select(:link_url, "COUNT(*) as total_clicks", "COUNT(DISTINCT subscription_id) as unique_clicks")
        .order(Arel.sql("COUNT(DISTINCT subscription_id) DESC"))
    end
  end
end
