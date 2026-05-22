# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      module AccountExtendedForm
        extend ActiveSupport::Concern

        included do
          include Decidim::Volunteering::UserValidationHelper
          include Decidim::VolunteeringPlat::DataFormattingHelper
          include Decidim::VolunteeringPlat::UserHelper
          include Decidim::Volunteering::ApplicationHelper

          attribute :phone_number, String
          attribute :pesel, String
          attribute :birth_date, Date
          attribute :street_name, String
          attribute :building_no, String
          attribute :apartment_no, String
          attribute :postal_code, String
          attribute :city, String
          attribute :passport_number, String
          attribute :residence_card_number, String
          attribute :id_type, String
          attribute :certificates, String
          attribute :no_pesel, ActiveModel::Type::Boolean, default: false
          attribute :first_name, String
          attribute :last_name, String
          attribute :languages, [LanguageForm], default: []
          attribute :messaging_email_notifications_enabled, ActiveModel::Type::Boolean, default: true
          attribute :partner_organization_name, String

          # adult consents
          attribute :rodo_profile_adult, :boolean

          validates :rodo_profile_adult,
                    acceptance: true,
                    if: ->(form) { form.current_user.organizer? || (form.current_user.volunteer? && form.current_user.additional_data.is_adult) }

          # minor consents
          attribute :rodo_profile_non_adult, :boolean

          validates :rodo_profile_non_adult,
                    acceptance: true,
                    if: ->(form) { form.current_user.volunteer? && !form.current_user.additional_data.is_adult }

          validates :birth_date, presence: true, if: :user_additional_data_required?
          validates :street_name, presence: true, if: :user_additional_data_required?
          validates :building_no, presence: true, if: :user_additional_data_required?
          validates :postal_code, presence: true, postal_code: true, if: :user_additional_data_required?
          validates :city, presence: true, if: :user_additional_data_required?
          validates :phone_number, presence: true, phone: true, if: :user_additional_data_required?
          validates :id_type, presence: true, inclusion: { in: %w[pesel passport residence_card] }, if: :user_additional_data_required?

          validate :pesel_uniqueness, if: :user_additional_data_required?
          validate :passport_number_uniqueness, if: :user_additional_data_required?
          validate :residence_card_number_uniqueness, if: :user_additional_data_required?
          validate :volunteer_age, if: :user_additional_data_required?
          validate :selected_id_document_presence, if: :user_additional_data_required?
          validate :pesel_validation, if: :user_additional_data_required?

          def user_additional_data_required?
            volunteer_user? && (user_offer_applications_count.positive? || context[:additional_data_required])
          end

          def user_offer_applications_count
            @user_offer_applications_count ||= current_user.applications.count
          end

          def populate_consents(model)
            consents = model.additional_data.given_consents

            self.rodo_profile_adult = consents["rodo_profile_adult"].present?
            self.rodo_profile_non_adult = consents["rodo_profile_non_adult"].present?
          end

          def map_model(model)
            map_additional_data(model)
            # Set default value for messaging notifications if additional_data is nil
            self.messaging_email_notifications_enabled = true if model.additional_data.nil?
            self.populate_consents(model)
          end

          def languages_list
            @languages ||= language_level_select_options
          end

          def language_levels_list
            @language_levels ||= proficiency_level_select_options
          end

          # Override the core unique_nickname validation to prevent NoMethodError on nil nickname
          def unique_nickname
            # Skip nickname validation - this application doesn't use nicknames
          end

          # Provide a safe nickname getter to prevent NoMethodError in core validations
          def nickname
            current_user&.nickname
          end

          # No-op setter for nickname to prevent errors
          def nickname=(value)
            # Ignore nickname assignment
          end

          # Ensure languages is always an array
          def languages
            super || []
          end

          # Override from_params to handle languages properly
          def self.from_params(params, additional_context = {})
            form = super(params, additional_context)

            # Ensure languages is properly initialized
            if params['languages'].present?
              form.languages = params['languages'].map do |key, language_params|
                next if language_params['deleted'] == 'true'

                language_form = LanguageForm.new(
                  language: language_params['language'],
                  language_proficiency_level: language_params['language_proficiency_level'],
                  deleted: language_params['deleted'] == 'true'
                )
                language_form
              end.compact
            else
              form.languages = []
            end

            form
          end

          # Override valid? to filter out nickname errors
          def valid?
            result = super
            # Remove any nickname-related errors
            errors.delete(:nickname)
            result
          end

          private

          def map_additional_data(model)
            return if model.additional_data.nil?

            self.first_name = model.additional_data&.first_name
            self.last_name = model.additional_data&.last_name
            self.pesel = model.additional_data&.pesel
            self.birth_date = model.additional_data&.birth_date
            self.street_name = model.additional_data&.street_name
            self.building_no = model.additional_data&.building_no
            self.apartment_no = model.additional_data&.apartment_no
            self.postal_code = format_zip_code(model.additional_data&.postal_code)
            self.city = model.additional_data&.city
            self.phone_number = normalize_phone_number(model.additional_data&.phone_number)
            self.certificates = model.additional_data&.certificates
            self.passport_number = model.additional_data&.passport_number
            self.residence_card_number = model.additional_data&.residence_card_number

            # Determine id_type based on which field has a value
            if model.additional_data&.pesel.present?
              self.id_type = 'pesel'
            elsif model.additional_data&.passport_number.present?
              self.id_type = 'passport'
            elsif model.additional_data&.residence_card_number.present?
              self.id_type = 'residence_card'
            end

            # Map languages more carefully
            if model.additional_data&.user_additional_data_languages&.any?
              self.languages = model.additional_data.user_additional_data_languages.map do |language|
                language_form = LanguageForm.new
                language_form.from_model(language)
                language_form
              end
            else
              self.languages = []
            end

            self.messaging_email_notifications_enabled = model.additional_data&.messaging_email_notifications_enabled.nil? ? true : model.additional_data&.messaging_email_notifications_enabled

            # Map partner organization name for partners
            if model.partner? && model.partner_organization.present?
              self.partner_organization_name = model.partner_organization.name
            end
          end

          def volunteer_user?
            current_user.volunteer?
          end

          def admin?
            current_user.admin?
          end

          def pesel_validation
            return unless id_type == 'pesel' && pesel.present?

            pesel_service = Decidim::VolunteeringPlat::PeselService.new

            return errors.add(:pesel, :invalid_pesel) unless pesel_service.valid_pesel?(pesel)

            extracted_birth_date = pesel_service.extract_birth_date_from_pesel(pesel)

            return errors.add(:pesel, :invalid_pesel_birth_date) if extracted_birth_date.blank?

            return errors.add(:pesel, :future_birth_date) if extracted_birth_date.future?

            errors.add(:pesel, :birthdate_mismatch) if extracted_birth_date != birth_date
          end

          # Remove the core unique_nickname validation callback to prevent errors
          def self.included(base)
            super
            # Remove all nickname-related validations
            if base.respond_to?(:_validators)
              base._validators.delete(:nickname)
            end

            # Remove validation callbacks that mention nickname
            if base.respond_to?(:_validate_callbacks)
              base._validate_callbacks.reject! do |callback|
                callback.filter.to_s.include?('nickname') || callback.filter == :unique_nickname
              end
            end

            # Override any presence validations for nickname
            base.class_eval do
              def self.validates_presence_of(*attr_names)
                options = attr_names.extract_options!
                attr_names.reject! { |attr| attr.to_s == 'nickname' }
                super(*attr_names, options) unless attr_names.empty?
              end
            end
          end

        end
      end
    end
  end
end
