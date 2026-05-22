# frozen_string_literal: true

module Decidim::Bulletin::Email
  # Composite enricher that chains multiple email enrichers
  class CompositeEmailEnricher < BaseEmailEnricher
    def self.enrich(html_content, *enrichers)
      new(*enrichers).enrich(html_content)
    end

    def initialize(*enrichers)
      @enrichers = enrichers.flatten
    end

    def enrich(html_content)
      @enrichers.reduce(html_content) do |content, enricher|
        enricher.enrich(content)
      end
    end

    private

    attr_reader :enrichers
  end
end
