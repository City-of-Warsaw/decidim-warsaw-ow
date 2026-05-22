# frozen_string_literal: true

module Decidim::Bulletin::Email
  # Email enricher that adds tracking elements to HTML emails
  # such as tracking pixels and tracked links
  class EmailEventsTrackingEnricher < BaseEmailEnricher
    def self.enrich(html_content, campaign_id, subscription_id)
      new(campaign_id, subscription_id).enrich(html_content)
    end

    def initialize(campaign_id, subscription_id)
      @campaign_id = campaign_id
      @subscription_id = subscription_id
    end

    # Adds tracking elements to HTML email content
    #
    # @param html_content [String] Original HTML email content
    # @return [String] Enhanced HTML with tracking elements
    def enrich(html_content)
      return html_content unless html_content_valid?(html_content)

      # Process the HTML content
      content_with_tracking = add_tracking_pixel(html_content)
      track_links(content_with_tracking)
    end

    private

    attr_reader :campaign_id, :subscription_id

    # Adds a tracking pixel to the HTML content
    #
    # @param html_content [String] Original HTML content
    # @return [String] HTML content with tracking pixel
    def add_tracking_pixel(html_content)
      id = @subscription_id
      if id.nil?
        id = "test_email_message"
      end
      tracking_url = Decidim::Bulletin::EmailUrlHelper.track_open_url(campaign_id, id)
      tracking_pixel = %(<img src="#{tracking_url}" alt="" width="1" height="1" style="display:none;border:0;width:1px;height:1px;" />)

      add_before_body_close(html_content, tracking_pixel)
    end

    # Adds tracking to all links in the HTML content
    #
    # @param html_content [String] HTML content with links
    # @return [String] HTML content with tracked links
    def track_links(html_content)
      # Don't try to parse if there's no anchor tags
      return html_content unless html_content.include?("<a ")

      begin
        require "nokogiri"

        # Parse the HTML
        doc = Nokogiri::HTML.fragment(html_content)

        # Find all links and replace with tracked versions
        doc.css("a[href]").each do |link|
          # Get the original URL
          original_url = link["href"]

          # Skip non-HTTP links like mailto: or javascript:
          next unless original_url.present? &&
                      (original_url.start_with?("http://") ||
                       original_url.start_with?("https://"))
          id = @subscription_id
          if id.nil?
            id = "test_email_message"
          end
          # Replace with tracked URL
          tracked_url = Decidim::Bulletin::EmailUrlHelper.track_click_url(
            campaign_id,
            id,
            original_url
          )

          link["href"] = tracked_url
        end

        # Return the modified HTML
        doc.to_html
      rescue StandardError => e
        # If anything goes wrong, return the original content
        Rails.logger.error("Error tracking links: #{e.message}")
        html_content
      end
    end
  end
end
