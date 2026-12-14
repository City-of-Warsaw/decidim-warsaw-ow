# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      # HMAC trigrams of an offer application's first and last name.
      # The stored digest cannot be reversed to the name. Search asks for every trigram of the phrase.
      class NameBlindIndex < ApplicationRecord
        self.table_name = "decidim_volunteering_name_blind_indexes"

        class MissingKey < StandardError; end

        INDEXED_ATTRIBUTES = %w(first_name last_name).freeze
        MINIMUM_SEARCH_LENGTH = 3
        POLISH_CHARACTERS = {
          "ą" => "a", "ć" => "c", "ę" => "e", "ł" => "l", "ń" => "n",
          "ó" => "o", "ś" => "s", "ź" => "z", "ż" => "z"
        }.freeze

        belongs_to :offer_application,
                   class_name: "Decidim::Volunteering::Offers::OfferApplication",
                   foreign_key: "decidim_volunteering_offer_application_id"

        def self.normalize(value)
          text = value.to_s.downcase
          text = text.gsub(/[ąćęłńóśźż]/, POLISH_CHARACTERS)
          text.gsub(/\s+/, " ").strip
        end

        def self.trigrams(normalized)
          return [] if normalized.length < MINIMUM_SEARCH_LENGTH

          (0..normalized.length - MINIMUM_SEARCH_LENGTH).map { |index| normalized[index, MINIMUM_SEARCH_LENGTH] }.uniq
        end

        def self.digest(trigram)
          OpenSSL::HMAC.hexdigest("SHA256", blind_index_key, trigram)
        end

        def self.blind_index_key
          key = Rails.application.config.x.blind_index_key.presence || ENV["BLIND_INDEX_KEY"].presence
          return key if key.present?

          raise MissingKey, "BLIND_INDEX_KEY is missing. Set it before encrypting or searching offer application names."
        end

        def self.rebuild_for(application)
          rows = rows_for(application)
          transaction do
            where(decidim_volunteering_offer_application_id: application.id).delete_all
            insert_all(rows) if rows.any?
          end
        end

        def self.rows_for(application)
          INDEXED_ATTRIBUTES.flat_map do |attribute_name|
            trigrams(normalize(application.public_send(attribute_name))).map do |trigram|
              {
                decidim_volunteering_offer_application_id: application.id,
                attribute_name: attribute_name,
                trigram_digest: digest(trigram)
              }
            end
          end
        end

        def self.current_for?(application)
          expected = rows_for(application).map { |row| [row[:attribute_name], row[:trigram_digest]] }
          stored = where(decidim_volunteering_offer_application_id: application.id).pluck(:attribute_name, :trigram_digest)
          stored.sort == expected.sort
        end

        # Returns nil when the phrase has no token long enough to search, so the caller leaves the list unfiltered.
        # Returns application ids (possibly empty) when the phrase can be matched.
        def self.matching_application_ids(phrase, application_ids:)
          tokens = search_tokens(phrase)
          return if tokens.empty?

          tokens.map { |token| ids_for_token(token, application_ids:) }.reduce(:&) || []
        end

        def self.search_tokens(phrase)
          normalize(phrase).split.select { |token| token.length >= MINIMUM_SEARCH_LENGTH }
        end

        def self.ids_for_token(token, application_ids:)
          digests = trigrams(normalize(token)).map { |trigram| digest(trigram) }
          return [] if digests.empty?

          INDEXED_ATTRIBUTES.flat_map do |attribute_name|
            where(attribute_name:, trigram_digest: digests, decidim_volunteering_offer_application_id: application_ids)
              .group(:decidim_volunteering_offer_application_id)
              .having("COUNT(DISTINCT trigram_digest) = ?", digests.size)
              .pluck(:decidim_volunteering_offer_application_id)
          end.uniq
        end
      end
    end
  end
end
