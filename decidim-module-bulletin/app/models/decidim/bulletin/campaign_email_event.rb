# frozen_string_literal: true

module Decidim
  module Bulletin
    class CampaignEmailEvent < ApplicationRecord
      self.table_name = "decidim_bulletin_campaign_email_events"

      belongs_to :campaign, class_name: "Decidim::Bulletin::Campaign"
      belongs_to :subscription, class_name: "Decidim::Bulletin::ListSubscription"

      validates :event_type, inclusion: { in: %w(sent opened clicked) }

      # Class methods for statistics
      def self.sent_count(campaign_id)
        where(campaign_id:, event_type: "sent").count
      end

      def self.unique_opens(campaign_id)
        where(campaign_id:, event_type: "opened")
          .select(:subscription_id)
          .distinct
          .count
      end

      def self.unique_clicks(campaign_id)
        where(campaign_id:, event_type: "clicked")
          .select(:subscription_id)
          .distinct
          .count
      end

      def self.open_rate(campaign_id)
        sent = sent_count(campaign_id).to_f
        return 0 if sent.zero?

        (unique_opens(campaign_id) / sent * 100).round(2)
      end

      def self.click_rate(campaign_id)
        sent = sent_count(campaign_id).to_f
        return 0 if sent.zero?

        (unique_clicks(campaign_id) / sent * 100).round(2)
      end

      def self.click_to_open_rate(campaign_id)
        opens = unique_opens(campaign_id).to_f
        return 0 if opens.zero?

        (unique_clicks(campaign_id) / opens * 100).round(2)
      end
    end
  end
end
