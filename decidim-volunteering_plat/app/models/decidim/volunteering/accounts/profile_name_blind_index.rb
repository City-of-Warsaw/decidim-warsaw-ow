# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # HMAC trigrams of a profile first and last name.
      # Digests are built with the same key and normalization as offer application names.
      class ProfileNameBlindIndex < ApplicationRecord
        self.table_name = "decidim_volunteering_profile_name_blind_indexes"

        INDEXED_ATTRIBUTES = %w(first_name last_name).freeze

        belongs_to :user_additional_data,
                   class_name: "Decidim::Volunteering::Accounts::UserAdditionalData",
                   foreign_key: "decidim_volunteering_user_additional_data_id"

        def self.rebuild_for(profile)
          rows = rows_for(profile)
          transaction do
            where(decidim_volunteering_user_additional_data_id: profile.id).delete_all
            insert_all(rows) if rows.any?
          end
        end

        def self.rows_for(profile)
          INDEXED_ATTRIBUTES.flat_map do |attribute_name|
            Offers::NameBlindIndex.trigrams(Offers::NameBlindIndex.normalize(profile.public_send(attribute_name))).map do |trigram|
              {
                decidim_volunteering_user_additional_data_id: profile.id,
                attribute_name: attribute_name,
                trigram_digest: Offers::NameBlindIndex.digest(trigram)
              }
            end
          end
        end

        def self.current_for?(profile)
          expected = rows_for(profile).map { |row| [row[:attribute_name], row[:trigram_digest]] }
          stored = where(decidim_volunteering_user_additional_data_id: profile.id).pluck(:attribute_name, :trigram_digest)
          stored.sort == expected.sort
        end

        # Returns nil when the phrase has no token long enough to search.
        # Returns profile ids (possibly empty) when the phrase can be matched.
        def self.matching_profile_ids(phrase)
          tokens = Offers::NameBlindIndex.search_tokens(phrase)
          return if tokens.empty?

          tokens.map { |token| ids_for_token(token) }.reduce(:&) || []
        end

        def self.ids_for_token(token)
          digests = Offers::NameBlindIndex.trigrams(Offers::NameBlindIndex.normalize(token)).map do |trigram|
            Offers::NameBlindIndex.digest(trigram)
          end
          return [] if digests.empty?

          INDEXED_ATTRIBUTES.flat_map do |attribute_name|
            where(attribute_name:, trigram_digest: digests)
              .group(:decidim_volunteering_user_additional_data_id)
              .having("COUNT(DISTINCT trigram_digest) = ?", digests.size)
              .pluck(:decidim_volunteering_user_additional_data_id)
          end.uniq
        end

        def self.user_ids_for(phrase)
          profile_ids = matching_profile_ids(phrase)
          return if profile_ids.nil?

          UserAdditionalData.where(id: profile_ids).pluck(:decidim_user_id)
        end

        def self.user_id_sql(column, user_ids)
          ids = Array(user_ids).map(&:to_i)
          ids = [0] if ids.empty?
          "#{column} IN (#{ids.join(",")})"
        end
      end
    end
  end
end
