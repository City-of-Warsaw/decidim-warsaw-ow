# frozen_string_literal: true

module Decidim::Bulletin::Email
  # Email enricher that adds unsubscribe footer to HTML emails
  class EmailUnsubscribeEnricher < BaseEmailEnricher
    def self.enrich(html_content, subscription)
      new(subscription).enrich(html_content)
    end

    def initialize(campaign_id, unsubscription_token)
      @campaign_id = campaign_id
      @unsubscription_token = unsubscription_token
    end

    def enrich(html_content)
      return html_content unless html_content_valid?(html_content)
      
      unsubscribe_url = Decidim::Bulletin::EmailUrlHelper.bulletin_unsubscribe_url(@campaign_id, @unsubscription_token)
      html_content = html_content.gsub("%{unsubscribe_url}", unsubscribe_url)
    end

    private

    attr_reader :subscription
  end
end
