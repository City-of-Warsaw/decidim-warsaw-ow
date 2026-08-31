# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class LanguageForm < Decidim::Form

        attribute :language, Integer
        attribute :language_proficiency_level, Integer
        attribute :deleted, :boolean, default: false

        validate :validate_selection

        def to_param
          return id.to_s if id.present?

          "language-id"
        end

        private

        def validate_selection
          return if language.present? && language_proficiency_level.present?

          errors.add(:language, :invalid) if language.blank?
          errors.add(:language_proficiency_level, :invalid) if language_proficiency_level.blank?
        end
      end
    end
  end
end
