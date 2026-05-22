# frozen_string_literal: true

module Decidim
  module Forms
    module Extended
      module Admin
        module QuestionForm
          extend ActiveSupport::Concern
          included do

            attribute :min_characters, Integer, default: 0

            validates :min_characters, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
            validate :valid_characters_length_ranges

            private

            def valid_characters_length_ranges
              return if min_characters.blank? || max_characters.blank? || min_characters <= max_characters

              errors.add(:min_characters, I18n.t("min_characters", scope: "decidim.forms.extended.admin.errors.characters_range"))
              errors.add(:max_characters, I18n.t("max_characters", scope: "decidim.forms.extended.admin.errors.characters_range"))
            end
          end
        end
      end
    end
  end
end
