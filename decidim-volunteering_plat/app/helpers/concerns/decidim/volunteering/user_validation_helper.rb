# frozen_string_literal: true

module Decidim
  module Volunteering
    module UserValidationHelper
      extend ActiveSupport::Concern

      included do

        VOLUNTEER_MIN_AGE = 13.freeze

        def pesel_uniqueness
          return if pesel.blank? || id_type != 'pesel'

          return unless identity_document_taken?(:pesel, pesel)

          errors.add(:pesel, :invalid_format)
        end

        def passport_number_uniqueness
          return if passport_number.blank? || id_type != 'passport'

          return unless identity_document_taken?(:passport_number, passport_number)

          errors.add(:passport_number, :invalid_format)
        end

        def residence_card_number_uniqueness
          return if residence_card_number.blank? || id_type != 'residence_card'

          return unless identity_document_taken?(:residence_card_number, residence_card_number)

          errors.add(:residence_card_number, :invalid_format)
        end

        def identity_document_taken?(attribute, value)
          normalized = Decidim::Volunteering::Accounts::UserAdditionalData.normalize_identity_document(attribute, value)
          return false if normalized.blank?

          Decidim::Volunteering::Accounts::UserAdditionalData
            .where.not(user: current_user)
            .where(attribute => normalized)
            .any?
        end

        def volunteer_age
          return if birth_date.blank?

          age = calculate_age(birth_date)

          errors.add(:birth_date, :minimum_age, age: VOLUNTEER_MIN_AGE) unless age >= VOLUNTEER_MIN_AGE
        end

        def alternative_document_presence
          errors.add(:base, :alternative_document_required) if no_pesel && passport_number.blank? && residence_card_number.blank?
        end

        def selected_id_document_presence
          case id_type
          when 'pesel'
            errors.add(:pesel, :blank) if pesel.blank?
          when 'passport'
            errors.add(:passport_number, :blank) if passport_number.blank?
          when 'residence_card'
            errors.add(:residence_card_number, :blank) if residence_card_number.blank?
          end
        end
      end
    end
  end
end
