# frozen_string_literal: true

module Decidim
  module Volunteering
    module Registration
      class VolunteerRegistrationForm < UserRegistrationForm

        include Decidim::HasUploadValidations
        include Decidim::VolunteeringPlat::UserHelper
        include Decidim::Volunteering::UserValidationHelper

        attribute :is_adult, Boolean
        attribute :guardian_consent_email, String
        attribute :tos_agreement, Boolean
        attribute :presidential_agreement, Boolean
        attribute :rodo, Boolean
        attribute :presidential_agreement_non_adult, Boolean
        attribute :rodo_non_adult, Boolean
        attribute :rodo_2_non_adult, Boolean

        validates :is_adult, inclusion: { in: [true, false], message: I18n.t("decidim.volunteering.registration.is_adult_required") }
        validates :guardian_consent_email, presence: true, if: ->(record) { record.is_adult == false }
        validates :guardian_consent_email, format: { with: URI::MailTo::EMAIL_REGEXP }, if: ->(record) { record.is_adult == false && record.guardian_consent_email.present? }
        validates :tos_agreement, presence: true
        validates :presidential_agreement, acceptance: true, if: ->(record) { record.is_adult == true }
        # rodo is optional - users can choose not to receive newsletters
        validates :presidential_agreement_non_adult, acceptance: true, if: ->(record) { record.is_adult == false }
        validates :rodo_non_adult, acceptance: true, if: ->(record) { record.is_adult == false }
        # rodo_2_non_adult is optional - parents can choose not to receive newsletters for their children

        def is_not_adult
          is_adult == false
        end

        validate :guardian_email_different_from_user_email

        private

        def guardian_email_different_from_user_email
          return unless is_adult == false && guardian_consent_email.present? && email.present?

          if guardian_consent_email.downcase == email.downcase
            errors.add(:guardian_consent_email, I18n.t("decidim.volunteering.registration.guardian_email_same_as_user"))
          end
        end

      end
    end
  end
end
