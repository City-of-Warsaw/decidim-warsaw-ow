# frozen_string_literal: true

module Decidim
  # Helpers for case-insensitive search that ignores Polish diacritics.
  module DiacriticInsensitiveSearch
    extend ActiveSupport::Concern

    POLISH_CHARS_FROM = "ąćęłńóśźż"
    POLISH_CHARS_TO = "acelnoszz"

    class_methods do
      def normalize_search_term(term)
        return if term.blank?

        ActiveRecord::Base.sanitize_sql_like(
          I18n.transliterate(term.to_s).downcase.strip
        )
      end

      def normalized_sql_column(column)
        "TRANSLATE(LOWER(#{column}), '#{POLISH_CHARS_FROM}', '#{POLISH_CHARS_TO}')"
      end

      def diacritic_insensitive_like(column, term_param: :term)
        "#{normalized_sql_column(column)} LIKE :#{term_param}"
      end
    end

    included do
      delegate :normalize_search_term, :normalized_sql_column, :diacritic_insensitive_like, to: :class
    end
  end
end
