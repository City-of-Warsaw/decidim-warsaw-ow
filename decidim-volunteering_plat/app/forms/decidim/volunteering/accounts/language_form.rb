# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      class LanguageForm < Decidim::Form

        attribute :language, Integer
        attribute :language_proficiency_level, Integer
        attribute :deleted, :boolean, default: false

        validate :validate_selection

        def to_param
          return id if id.present?

          "language-id"
        end

        def from_model(model)
          self.language = model.decidim_volunteering_language_id
          self.language_proficiency_level = model.decidim_volunteering_language_proficiency_level_id
          self.deleted = model.respond_to?(:deleted?) ? model.deleted? : false
        end

        def user_offer_applications_count
          @user_offer_applications_count ||= current_user.applications.count
        end

        private

        def validate_selection
          # Skip validation for deleted languages or when both fields are empty (allows for empty language forms)
          return if deleted || (language.blank? && language_proficiency_level.blank?) || user_offer_applications_count.zero?
          return if language.present? && language_proficiency_level.present?

          errors.add(:language, :invalid) if language.blank?
          errors.add(:language_proficiency_level, :invalid) if language_proficiency_level.blank?
        end
      end
    end
  end
end
