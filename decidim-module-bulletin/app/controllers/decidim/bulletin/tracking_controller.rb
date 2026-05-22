# frozen_string_literal: true

module Decidim
  module Bulletin
    class TrackingController < ::Decidim::ApplicationController
      skip_before_action :verify_authenticity_token

      # Handle tracking pixel requests for email opens
      def track_open
        campaign_id = params[:campaign_id]
        subscription_id = params[:subscription_id]

        # Create open event if campaign and subscription exist
        if campaign_id.present? && subscription_id.present?
          campaign = Decidim::Bulletin::Campaign.find_by(id: campaign_id)
          subscription = Decidim::Bulletin::ListSubscription.find_by(id: subscription_id)

          # Only record first open if it doesn't exist yet
          if campaign && subscription && !Decidim::Bulletin::CampaignEmailEvent.exists?(
            campaign_id:,
            subscription_id:,
            event_type: "opened"
          )
            Decidim::Bulletin::CampaignEmailEvent.create!(
              campaign_id:,
              subscription_id:,
              event_type: "opened"
            )
          end
        end

        # Return a transparent 1x1 pixel GIF
        send_data(
          Base64.decode64("R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7"),
          type: "image/gif",
          disposition: "inline"
        )
      end

      # Handle link click tracking and redirect to the target URL
      def track_click
        campaign_id = params[:campaign_id]
        subscription_id = params[:subscription_id]
        target_url = params[:url]

        # Create click event if campaign and subscription exist
        if campaign_id.present? && subscription_id.present? && target_url.present?
          campaign = Decidim::Bulletin::Campaign.find_by(id: campaign_id)
          subscription = Decidim::Bulletin::ListSubscription.find_by(id: subscription_id)

          if campaign && subscription
            Decidim::Bulletin::CampaignEmailEvent.create!(
              campaign_id:,
              subscription_id:,
              event_type: "clicked",
              link_url: target_url
            )
          end
        end

        # Redirect to the target URL
        # Use a fallback URL in case the target URL is missing
        redirect_url = (target_url.presence || root_path)
        redirect_to redirect_url, allow_other_host: true
      end
    end
  end
end
