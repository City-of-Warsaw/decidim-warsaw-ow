# frozen_string_literal: true

module Decidim
  module Bulletin
    module EmailUrlHelper
      # Helper method to get the application host for a campaign's organization
      def self.get_root_url(campaign)
        organization = campaign.organization
        self.get_root_url_for_organization(organization)
      end

      def self.get_root_url_for_organization(organization)
        protocol = if Rails.application.config.force_ssl
                     "https"
                   elsif Rails.env.production?
                     "https" # Default to https in production
                   elsif organization.host.include?("localhost") || Rails.env.development?
                     "http"
                   else
                     "https"
                   end
        url_options = {
          host: organization.host,
          protocol:,
          port: Rails.application.config.action_mailer.default_url_options&.dig(:port)
        }.compact
        base_url = "#{url_options[:protocol]}://#{url_options[:host]}"

        # Only add port if it's non-standard
        if url_options[:port] &&
           !((url_options[:protocol] == "http" && url_options[:port].to_i == 80) ||
             (url_options[:protocol] == "https" && url_options[:port].to_i == 443))
          base_url += ":#{url_options[:port]}"
        end

        base_url
      end

      # Helper method to get the tracking URL for opens
      def self.track_open_url(campaign_id, subscription_id)
        campaign ||= Decidim::Bulletin::Campaign.find_by(id: campaign_id)
        root_url = get_root_url(campaign)

        "#{root_url}/bulletin/track/#{campaign_id}/#{subscription_id}/open"
      end

      # Helper method to get the tracking URL for link clicks
      def self.track_click_url(campaign_id, subscription_id, target_url)
        campaign ||= Decidim::Bulletin::Campaign.find_by(id: campaign_id)
        root_url = get_root_url(campaign)

        base_url = "#{root_url}/bulletin/track/#{campaign_id}/#{subscription_id}/click"
        "#{base_url}?url=#{CGI.escape(target_url)}"
      end

      def self.bulletin_unsubscribe_url(campaign_id, token)
        campaign ||= Decidim::Bulletin::Campaign.find_by(id: campaign_id)
        root_url = get_root_url(campaign)
        url = "#{root_url}/bulletin/unsubscribe/#{token}"
      end

      def self.confirm_subscription_url(organization, token)
        root_url = get_root_url_for_organization(organization)
        url = "#{root_url}/bulletin/subscription/confirm?token=#{token}"
      end
    end
  end
end
