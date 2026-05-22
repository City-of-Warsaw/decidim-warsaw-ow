# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferGroupRegistrationForm < Decidim::Form

        include Decidim::VolunteeringPlat::DataFormattingHelper

        attribute :institution_name, String
        attribute :contact_first_name, String
        attribute :contact_last_name, String
        attribute :contact_phone_no, String
        attribute :contact_email, String
        attribute :group_size, Integer
        attribute :group_volunteer_min_age, Integer
        attribute :group_volunteer_max_age, Integer
        attribute :application_status, String
        attribute :application_type, String
        attribute :questionnaire, Decidim::Volunteering::ApplicationQuestionnaireForm

        attribute :agreement, :boolean, default: false
        
        # Consent attributes for group applications
        attribute :consent_group_1, Boolean
        attribute :consent_group_2, Boolean

        validates :contact_first_name, :contact_last_name, :contact_phone_no, :contact_email, :group_size, :group_volunteer_min_age, :group_volunteer_max_age, :application_type, presence: true
        validates :contact_phone_no, phone: true
        validates :consent_group_1, acceptance: true
        validates :consent_group_2, acceptance: true
        validates :contact_email, "valid_email_2/email": { message: I18n.t("errors.attributes.email.invalid_email") }
        validates :group_volunteer_min_age, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
        validates :group_volunteer_max_age, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

        validate :validate_institution_name
        validate :validate_group_size
        validate :validate_application_type
        validate :validate_age_range

        def populate(current_user, offer)
          if current_user.present?
            self.contact_first_name = current_user.additional_data.first_name
            self.contact_last_name = current_user.additional_data.last_name
            self.contact_phone_no = format_phone_number(current_user.additional_data.phone_number) if current_user.additional_data.phone_number
            self.contact_email = current_user.email
          end
          self.questionnaire = Decidim::Volunteering::ApplicationQuestionnaireForm.from_model(offer.questionnaire) if offer.questionnaire.present?
        end

        def family_group_selected?
          application_type == "family_groups"
        end

        private

        def validate_application_type
          return if offer.recipients.member?(application_type)

          errors.add(:application_type, I18n.t("errors.attributes.application_type.invalid_application_type"))
        end

        def validate_group_size
          return if group_size >= offer.group_min_size && group_size <= offer.group_max_size

          errors.add(:group_size, I18n.t("errors.attributes.group_size.between_min_and_max", min: offer.group_min_size, max: offer.group_max_size))
        end

        def validate_age_range
          return if group_volunteer_min_age.blank? || group_volunteer_max_age.blank?

          if group_volunteer_min_age > group_volunteer_max_age
            errors.add(:group_volunteer_min_age, :min_age_greater_than_max_age)
            errors.add(:group_volunteer_max_age, :max_age_lower_than_min_age)
          end
        end

        def validate_institution_name
          return unless %w(employees_groups scholar_groups).member?(application_type)

          errors.add(:institution_name, :required) if institution_name.empty?
        end

        def consent_accepted?
          return consent_individual_adult_1.present? && consent_individual_adult_2.present? if is_adult?

          consent_individual_minor_1.present? && consent_individual_minor_2.present?
        end

        def offer
          @offer ||= context[:offer]
        end
      end
    end
  end
end
