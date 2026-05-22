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
      @unique_opens ||= campaign.email_events
                                .where(event_type: "opened")
                                .select(:subscription_id)
                                .distinct
                                .count
    end

    def open_rate
      return 0 if sent_count.zero?

      (unique_opens.to_f / sent_count * 100).round(2)
    end

    def unique_clicks
      @unique_clicks ||= campaign.email_events
                                 .where(event_type: "clicked")
                                 .select(:subscription_id)
                                 .distinct
                                 .count
    end

    def click_rate
      return 0 if sent_count.zero?

      (unique_clicks.to_f / sent_count * 100).round(2)
    end

    def click_to_open_rate
      return 0 if unique_opens.zero?

      (unique_clicks.to_f / unique_opens * 100).round(2)
    end

    def link_clicks
      @link_clicks ||= Decidim::Bulletin::Admin::CampaignLinkClicksQuery.new(campaign).query
    end
  end
end
