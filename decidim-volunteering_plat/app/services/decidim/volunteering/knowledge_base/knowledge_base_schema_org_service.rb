# frozen_string_literal: true

module Decidim
  module Volunteering
    module KnowledgeBase
      class KnowledgeBaseSchemaOrgService
        include SanitizeHelper

        def initialize(article)
          @article = article
        end

        def build
          {
            "@context": "https://schema.org",
            "@type": "Article",
            "headline": strip_tags(translated_attribute(@article.title)).squish,
            "articleBody": strip_tags(translated_attribute(@article.body)).squish
          }.to_json
        end
      end
    end
  end
end
