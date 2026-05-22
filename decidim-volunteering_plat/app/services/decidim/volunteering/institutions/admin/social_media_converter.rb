# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        class SocialMediaConverter
          def self.hash_to_form_arrays(social_media_hash)
            return [[], []] if social_media_hash.blank?

            if social_media_hash.is_a?(Array)
              # Old format - array of objects with label/url
              labels = social_media_hash.map { |h| h["label"] || h[:label] }.compact
              urls = social_media_hash.map { |h| h["url"] || h[:url] }.compact
            elsif social_media_hash.is_a?(Hash)
              # New format - hash with platform names as keys and URLs as values
              labels = social_media_hash.keys
              urls = social_media_hash.values
            else
              labels = []
              urls = []
            end

            [labels, urls]
          end

          def self.form_arrays_to_hash(labels, urls)
            return {} if labels.blank? || urls.blank?

            social_media = {}
            labels.each_with_index do |label, idx|
              url = urls[idx]
              next if label.blank? || url.blank?
              
              social_media[label] = url
            end

            social_media
          end
        end
      end
    end
  end
end
