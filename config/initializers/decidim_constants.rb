# frozen_string_literal: true

# Global configuration for Decidim Warsaw OW application
# This file defines constants used across multiple modules and concerns

module Decidim
  # Allowed locales for JSONB queries and locale validation
  # Used in SQL queries to prevent injection attacks via locale parameter
  # Matches the available_locales configuration in config/initializers/decidim.rb
  ALLOWED_LOCALES = %w[pl en].freeze

  # Primary (fallback) locale used when content is not available in the requested locale.
  # Polish is the primary language of this application - all content is guaranteed to
  # exist in Polish, while other locales may have incomplete translations.
  PRIMARY_LOCALE = "pl".freeze

  # Allowed sort directions for ORDER BY clauses
  # Used in SQL queries to prevent injection attacks via sort parameters
  ALLOWED_SORT_DIRECTIONS = %w[asc desc ASC DESC].freeze
end
