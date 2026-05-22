# frozen_string_literal: true

module Decidim
  module Volunteering
    module Invitations
      class VolunteerInvitationForm < Decidim::Form

        include Decidim::HasUploadValidations
        include Decidim::VolunteeringPlat::UserHelper
        include Decidim::Volunteering::UserValidationHelper

        attribute :invitation_token, String
        attribute :first_name, String
        attribute :last_name, String
        attribute :email, String
        attribute :password, String
        attribute :password_confirm, String
        attribute :is_adult, Boolean
        attribute :guardian_consent_email, String
        attribute :tos_agreement, Boolean
        attribute :newsletter, Boolean
        attribute :presidential_agreement, Boolean
        attribute :rodo, Boolean
        attribute :presidential_agreement_non_adult, Boolean
        attribute :rodo_non_adult, Boolean
        attribute :rodo_2_non_adult, Boolean

        validates :first_name, presence: true
        validates :last_name, presence: true
        validates :email, presence: true
        validates :password, presence: true
        validates :password_confirm, presence: true
        validates :invitation_token, presence: true
        validates :is_adult, inclusion: { in: [true, false], message: I18n.t("decidim.volunteering.registration.is_adult_required") }
        validates :guardian_consent_email, presence: true, if: ->(record) { record.is_adult == false }
        validates :guardian_consent_email, format: { with: URI::MailTo::EMAIL_REGEXP }, if: ->(record) { record.is_adult == false && record.guardian_consent_email.present? }
        validates :tos_agreement, presence: true
        validates :presidential_agreement, acceptance: true, if: ->(record) { record.is_adult == true }
        # rodo is optional - users can choose not to receive newsletters
        validates :presidential_agreement_non_adult, acceptance: true, if: ->(record) { record.is_adult == false }
        validates :rodo_non_adult, acceptance: true, if: ->(record) { record.is_adult == false }
        # rodo_2_non_adult is optional - parents can choose not to receive newsletters for their children
        validates :newsletter, inclusion: { in: [true, false] }
        validate :guardian_email_different_from_user_email
        validate :passwords_match

        private

        def passwords_match
          return if password == password_confirm

          errors.add(:password, :password_not_match)
          errors.add(:password_confirm, I18n.t("errors.attributes.password.password_not_match"))
        end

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
