# frozen_string_literal: true

module Decidim
  module Admin
    module Officializations
      class AccountForm < Decidim::Form

        include Decidim::VolunteeringPlat::UserHelper
        include Decidim::VolunteeringPlat::DataFormattingHelper

        delegate :organizer?, :partner?, :volunteer?, to: :user

        mimic :user

        attribute :email, String
        attribute :password, String
        attribute :password_confirmation, String
        attribute :first_name, String
        attribute :last_name, String
        attribute :phone_number, String
        attribute :street_name, String
        attribute :building_no, String
        attribute :apartment_no, String
        attribute :postal_code, String
        attribute :city, String
        attribute :birth_date, Date
        attribute :guardian_consent_email, String
        attribute :pesel, String
        attribute :residence_card_number, String
        attribute :passport_number, String
        attribute :certificates, String
        attribute :languages, [Decidim::Volunteering::Accounts::LanguageForm]
        attribute :partner_organization, Integer

        validates :email, presence: true, "valid_email2/email": { disposable: true }
        validates :first_name, :last_name, presence: true

        validates :birth_date, :street_name, :building_no, :city, presence: true, if: :volunteer?
        validates :postal_code, postal_code: true, presence: true, if: :volunteer?

        validates :partner_organization, presence: true, if: :partner?

        validates :phone_number, phone: true, presence: true, if: :organizer?

        validate :passwords_match
        validate :unique_email
        validate :valid_guardian_consent_email
        validate :valid_identification_data
        validate :unique_languages

        def map_model(model)
          self.first_name = model.additional_data&.first_name
          self.last_name = model.additional_data&.last_name
          self.phone_number = format_phone_number(model.additional_data&.phone_number)
          self.street_name = model.additional_data&.street_name
          self.building_no = model.additional_data&.building_no
          self.apartment_no = model.additional_data&.apartment_no
          self.postal_code = format_zip_code(model.additional_data&.postal_code)
          self.city = model.additional_data&.city
          self.birth_date = model.additional_data&.birth_date
          self.guardian_consent_email = model.additional_data&.guardian_consent_email
          self.pesel = model.additional_data&.pesel
          self.residence_card_number = model.additional_data&.residence_card_number
          self.passport_number = model.additional_data&.passport_number
          self.certificates = model.additional_data&.certificates
          self.partner_organization = model.additional_data&.partner_organization
          self.languages = model.additional_data
                             &.user_additional_data_languages
                             &.map { |language| Decidim::Volunteering::Accounts::LanguageForm.from_model(language) }
        end



        private

        def passwords_match
          return if password.blank? || password_confirmation.blank?

          if password != password_confirmation
            errors.add(:password, :passwords_mismatch)
            errors.add(:password_confirmation, :passwords_mismatch)
          end
        end

        def unique_email
          return true if Decidim::UserBaseEntity.where(
            organization: current_organization,
            email:
          ).where.not(id: user.id).empty?

          errors.add :email, :taken
          false
        end

        def unique_languages
          return unless volunteer?

          selected_languages = languages.reject(&:deleted).map(&:language).compact_blank

          duplicated_languages = selected_languages.select { |language| selected_languages.count(language) > 1 }.uniq

          return if duplicated_languages.empty?

          languages.each do |language|
            language.errors.add(:language, :duplicated_language) if duplicated_languages.include?(language.language)
          end
        end

        def valid_guardian_consent_email
          return unless birth_date.present? && volunteer?

          errors.add(:guardian_consent_email, :required) if guardian_consent_email.blank? && calculate_age(birth_date) < 18
        end

        def valid_identification_data
          return unless volunteer?

          if pesel.blank? && residence_card_number.blank? && passport_number.blank?
            fields = %w(pesel residence_card_number passport_number)
                     .map { |field| I18n.t("activemodel.attributes.user.#{field}") }
                     .join(", ")
            errors.add(:base, :identification_data_required, fields:)
            errors.add(:pesel)
            errors.add(:passport_number)
            errors.add(:residence_card_number)
            return
          end

          if pesel.present?
            PeselValidator.new(attributes: [:pesel]).validate_each(self, :pesel, pesel)
          else
            errors.add(:residence_card_number) if residence_card_number.blank?
            errors.add(:passport_number) if passport_number.blank?
          end
        end

        def user
          @user ||= context[:user]
        end
      end
    end
  end
end
