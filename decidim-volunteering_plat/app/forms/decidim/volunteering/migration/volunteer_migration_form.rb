# frozen_string_literal: true

module Decidim
  module Volunteering
    module Migration
      class VolunteerMigrationForm < Decidim::Form
        include Decidim::HasUploadValidations
        include Decidim::VolunteeringPlat::UserHelper
        include Decidim::Volunteering::UserValidationHelper

        attribute :first_name, String
        attribute :last_name, String
        attribute :email, String
        attribute :is_adult, Boolean
        attribute :guardian_consent_email, String
        attribute :tos_agreement, Boolean
        attribute :presidential_agreement, Boolean
        attribute :rodo, Boolean
        attribute :presidential_agreement_non_adult, Boolean
        attribute :rodo_non_adult, Boolean
        attribute :rodo_2_non_adult, Boolean

        validates :first_name, presence: true
        validates :last_name, presence: true
        validates :email, presence: true
        validates :is_adult, inclusion: { in: [true, false], message: I18n.t("decidim.volunteering.registration.is_adult_required") }
        validates :guardian_consent_email, presence: true, if: ->(record) { record.is_adult == false }
        validates :guardian_consent_email, format: { with: URI::MailTo::EMAIL_REGEXP }, if: ->(record) { record.is_adult == false && record.guardian_consent_email.present? }
        validates :tos_agreement, presence: true
        validates :presidential_agreement, acceptance: true, if: ->(record) { record.is_adult == true }
        # rodo is optional - users can choose not to receive newsletters
        validates :presidential_agreement_non_adult, acceptance: true, if: ->(record) { record.is_adult == false }
        validates :rodo_non_adult, acceptance: true, if: ->(record) { record.is_adult == false }
        # rodo_2_non_adult is optional - parents can choose not to receive newsletters for their children
        validate :guardian_email_different_from_user_email

        def user
          @user ||= context[:current_user]
        end

        def migrated_user_data
          @migrated_user_data ||= user.volunteering_user_additional_data
        end

        def map_model(current_user)
          self.email = current_user.email
          
          # Populate first_name and last_name from migrated user data if available
          if migrated_user_data.present?
            self.first_name = migrated_user_data.first_name if migrated_user_data.first_name.present?
            self.last_name = migrated_user_data.last_name if migrated_user_data.last_name.present?
          end
        end

        private

        def guardian_email_different_from_user_email
          return unless is_adult == false && guardian_consent_email.present? && user&.email.present?

          errors.add(:guardian_consent_email, I18n.t("decidim.volunteering.migration.guardian_email_same_as_user")) if guardian_consent_email.downcase == user.email.downcase
        end
      end
    end
  end
end
