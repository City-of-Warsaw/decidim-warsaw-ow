# frozen_string_literal: true

module Decidim::Bulletin::Admin
  # This class acts as a presenter for campaign statistics
  # It encapsulates the logic for calculating various email metrics
  class CampaignStatsPresenter
    attr_reader :campaign

    def initialize(campaign)
      @campaign = campaign
    end

    def sent_count
      @sent_count ||= campaign.email_events.where(event_type: "sent").count
    end

    def unique_opens
      @unique_opens ||= Decidim::Bulletin::Admin::CampaignUniqueOpensQuery.new(campaign).query
    end

    def unique_clicks
      @unique_clicks ||= Decidim::Bulletin::Admin::CampaignUniqueClicksQuery.new(campaign).query
    end

    def link_clicks
      @link_clicks ||= Decidim::Bulletin::Admin::CampaignLinkClicksQuery.new(campaign).query
    end
  end
end
