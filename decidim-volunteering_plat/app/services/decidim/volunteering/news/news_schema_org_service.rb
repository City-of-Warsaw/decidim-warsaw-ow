# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      class NewsSchemaOrgService
        include SanitizeHelper
        include Rails.application.routes.url_helpers

        def initialize(news)
          @news = news
        end

        def build
          {
            "@context": "https://schema.org",
            "@type": "NewsArticle",
            "mainEntityOfPage": {
              "@type": "WebPage",
              "@id": Decidim::Volunteering::News::Engine.routes.url_helpers.news_url(@news.slug, host: @news.organization.host)
            },
            "headline": translated_attribute(@news.title),
            "articleBody": strip_tags(translated_attribute(@news.body).html_safe),
            "datePublished": @news.published_at&.to_date
          }.to_json
        end
      end
    end
  end
end
