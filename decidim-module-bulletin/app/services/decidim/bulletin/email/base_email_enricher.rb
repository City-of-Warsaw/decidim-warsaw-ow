# frozen_string_literal: true

module Decidim::Bulletin::Email
  # Base interface for email content enrichers
  # All email enrichers should inherit from this class and implement the enrich method
  class BaseEmailEnricher
    # Abstract method that must be implemented by subclasses
    # @param html_content [String] Original HTML email content
    # @return [String] Enhanced HTML content
    def enrich(html_content)
      raise NotImplementedError, "Subclasses must implement #enrich method"
    end

    # Helper method to check if content is valid HTML
    # @param content [String] HTML content to check
    # @return [Boolean] True if content can be enhanced
    def html_content_valid?(content)
      return false if content.blank?
      return false unless content.is_a?(String)

      # Basic check for HTML content
      content.include?("<html") || content.include?("<body") || content.include?("<div")
    end

    # Helper method to safely add content before closing body tag
    # @param html_content [String] Original HTML content
    # @param additional_content [String] Content to add before </body>
    # @return [String] Modified HTML content
    def add_before_body_close(html_content, additional_content)
      if html_content.include?("</body>")
        html_content.gsub("</body>", "#{additional_content}</body>")
      else
        # If no closing body tag, append to the end
        html_content + additional_content
      end
    end
  end
end
