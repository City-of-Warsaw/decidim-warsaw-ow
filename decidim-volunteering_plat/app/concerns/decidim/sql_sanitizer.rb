# frozen_string_literal: true

module Decidim
  # Security module providing SQL sanitization helpers to prevent SQL injection attacks.
  # This module provides safe methods for handling user-controlled or dynamic values
  # that need to be interpolated into SQL queries.
  module SqlSanitizer
    extend ActiveSupport::Concern

    # Use global constants from Decidim module (defined in config/initializers/decidim_constants.rb)
    # This ensures consistency across the entire application

    class_methods do
      # Returns a safe locale string for use in SQL queries.
      # Validates against allowed locales to prevent SQL injection.
      #
      # @param locale [String, Symbol] the locale to sanitize (defaults to I18n.locale)
      # @return [String] a safe locale string, defaults to 'pl' if invalid
      def safe_locale(locale = I18n.locale)
        locale_str = locale.to_s.downcase
        Decidim::ALLOWED_LOCALES.include?(locale_str) ? locale_str : Decidim::PRIMARY_LOCALE
      end

      # Returns a safe sort direction for use in SQL queries.
      # Validates against allowed directions to prevent SQL injection.
      #
      # @param direction [String, Symbol] the sort direction to sanitize
      # @return [String] a safe sort direction ('asc' or 'desc'), defaults to 'asc'
      def safe_sort_direction(direction)
        dir_str = direction.to_s.upcase
        Decidim::ALLOWED_SORT_DIRECTIONS.map(&:upcase).include?(dir_str) ? dir_str : "ASC"
      end

      # Generates a safe JSONB accessor SQL fragment for a given column and locale.
      # Uses parameterized approach where possible.
      #
      # @param column [String] the JSONB column name (e.g., 'title', 'body')
      # @param table [String, nil] optional table name prefix
      # @param locale [String, Symbol] the locale to use (defaults to I18n.locale)
      # @return [String] safe SQL fragment for JSONB key access
      def safe_jsonb_accessor(column, table: nil, locale: I18n.locale)
        safe_loc = safe_locale(locale)
        sanitized_column = ActiveRecord::Base.connection.quote_column_name(column)
        if table
          sanitized_table = ActiveRecord::Base.connection.quote_table_name(table)
          "#{sanitized_table}.#{sanitized_column}->>'#{safe_loc}'"
        else
          "#{sanitized_column}->>'#{safe_loc}'"
        end
      end

      # Generates a SQL COALESCE expression for JSONB full-text search with locale fallback.
      #
      # When the requested locale is not the primary locale, the expression falls back to
      # primary locale content if the requested locale value is absent or empty. This ensures
      # search results include content that has only been entered in the primary language.
      #
      # Example output for locale='en':
      #   COALESCE(NULLIF("title" ->> 'en', ''), "title" ->> 'pl', '')
      #
      # Example output for locale='pl' (no fallback needed):
      #   COALESCE("title" ->> 'pl', '')
      #
      # @param column [String] the JSONB column name (e.g., 'title', 'body')
      # @param table [String, nil] optional table name prefix
      # @param locale [String, Symbol] the locale to use (defaults to I18n.locale)
      # @return [String] safe SQL COALESCE expression for localized JSONB search
      def localized_jsonb_search_expr(column, table: nil, locale: I18n.locale)
        safe_loc = safe_locale(locale)
        sanitized_column = ActiveRecord::Base.connection.quote_column_name(column)
        col_ref = if table
          "#{ActiveRecord::Base.connection.quote_table_name(table)}.#{sanitized_column}"
        else
          sanitized_column
        end

        if safe_loc == Decidim::PRIMARY_LOCALE
          "COALESCE(#{col_ref} ->> '#{safe_loc}', '')"
        else
          "COALESCE(NULLIF(#{col_ref} ->> '#{safe_loc}', ''), #{col_ref} ->> '#{Decidim::PRIMARY_LOCALE}', '')"
        end
      end
    end

    included do
      # Instance method versions of the class methods for convenience
      def safe_locale(locale = I18n.locale)
        self.class.safe_locale(locale)
      end

      def safe_sort_direction(direction)
        self.class.safe_sort_direction(direction)
      end

      def safe_jsonb_accessor(column, table: nil, locale: I18n.locale)
        self.class.safe_jsonb_accessor(column, table: table, locale: locale)
      end

      def localized_jsonb_search_expr(column, table: nil, locale: I18n.locale)
        self.class.localized_jsonb_search_expr(column, table: table, locale: locale)
      end
    end
  end
end
