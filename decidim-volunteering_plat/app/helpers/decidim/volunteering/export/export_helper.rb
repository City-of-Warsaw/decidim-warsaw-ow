# frozen_string_literal: true

module Decidim
  module Volunteering
    module Export
      # Helper methods for export functionality
      module ExportHelper
        extend self

        # Sanitizes and truncates filename to be safe for file systems
        # @param name [String] the original name
        # @param max_length [Integer] maximum length (default: 20)
        # @return [String] sanitized filename part
        def sanitize_filename(name, max_length: 20)
          return 'unknown' if name.blank?
          
          # Remove HTML tags, normalize and transliterate
          sanitized = ActionView::Base.full_sanitizer.sanitize(name.to_s)
          sanitized = I18n.transliterate(sanitized)
          
          # Replace non-alphanumeric characters with underscores
          sanitized = sanitized.gsub(/[^a-zA-Z0-9\-_]/, '_')
          
          # Remove multiple consecutive underscores
          sanitized = sanitized.gsub(/_+/, '_')
          
          # Remove leading/trailing underscores
          sanitized = sanitized.strip.gsub(/^_+|_+$/, '')
          
          # Truncate to max length
          sanitized = sanitized[0...max_length] if sanitized.length > max_length
          
          # Ensure we don't end with underscore after truncation
          sanitized = sanitized.gsub(/_+$/, '')
          
          # Return 'unknown' if nothing left after sanitization
          sanitized.present? ? sanitized : 'unknown'
        end
      end
    end
  end
end
