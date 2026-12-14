# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferIndividualRegistrationForm < Decidim::Form

        include Decidim::VolunteeringPlat::DataFormattingHelper
        include Decidim::Volunteering::ApplicationHelper
        include Decidim::VolunteeringPlat::UserHelper
        include Decidim::Volunteering::Offers::VolunteerLimits

        attribute :first_name, String
        attribute :last_name, String
        attribute :pesel, String
        attribute :birth_date, Date
        attribute :email, String
        attribute :phone_number, String
        attribute :residence_card_number, String
        attribute :passport_number, String

        attribute :street_name, String
        attribute :building_no, String
        attribute :apartment_no, String
        attribute :postal_code, String
        attribute :city, String

        attribute :offer_positions, [Integer]
        attribute :application_status, String
        attribute :application_type, String
        attribute :languages, [LanguageForm]
        attribute :questionnaire, Decidim::Volunteering::Offers::QuestionnaireForm
        attribute :offer_id, Integer

        # Consent attributes for adults
        attribute :consent_individual_adult_1, Boolean
        attribute :consent_individual_adult_2, Boolean

        # Consent attributes for minors
        attribute :consent_individual_minor_1, Boolean
        attribute :consent_individual_minor_2, Boolean

        validates :first_name, :last_name, :birth_date, :email, :phone_number, :street_name, :building_no, :postal_code, :city, presence: true
        validates :phone_number, phone: true
        validates :postal_code, postal_code: true
        validates :email, "valid_email_2/email": { message: :invalid_email }

        # Consent validations - for adults
        validates :consent_individual_adult_1, acceptance: true, if: -> { is_adult? }
        validates :consent_individual_adult_2, acceptance: true, if: -> { is_adult? }

        # Consent validations - for minors
        validates :consent_individual_minor_1, acceptance: true, unless: -> { is_adult? }
        validates :consent_individual_minor_2, acceptance: true, unless: -> { is_adult? }

        validate :validate_language_selection
        validate :validate_position_selection
        validate :validate_position_limit
        validate :validate_unique_language_selection
        validate :validate_age

        def self.from_params(params, additional_context = {})
          form = super(params, additional_context)

          params_hash = params.respond_to?(:to_unsafe_h) ? params.to_unsafe_h : params.dup
          registration_params = params_hash["offer_individual_registration"] || {}
          languages_raw = registration_params["languages"]

          if languages_raw.is_a?(Hash) && languages_raw.present?
            form.languages = languages_raw.filter_map do |_key, language_params|
              next if language_params["deleted"] == "true"

              LanguageForm.new(
                language: language_params["language"],
                language_proficiency_level: language_params["language_proficiency_level"]
              )
            end
          end

          form
        end

        def languages_list
          @languages ||= language_level_select_options
        end

        def language_levels_list
          @language_levels ||= proficiency_level_select_options
        end

        def populate(current_user, offer)
          self.offer_id = offer.id
          self.first_name = current_user&.additional_data&.first_name
          self.last_name = current_user&.additional_data&.last_name
          self.birth_date = current_user&.additional_data&.birth_date&.to_date
          self.pesel = current_user&.additional_data&.pesel
          self.passport_number = current_user&.additional_data&.passport_number
          self.residence_card_number = current_user&.additional_data&.residence_card_number
          self.email = current_user.email
          self.phone_number = format_phone_number(current_user&.additional_data&.phone_number)
          self.street_name = current_user&.additional_data&.street_name
          self.building_no = current_user&.additional_data&.building_no
          self.apartment_no = current_user&.additional_data&.apartment_no
          self.postal_code = format_zip_code(current_user&.additional_data&.postal_code)
          self.city = current_user&.additional_data&.city
          self.questionnaire = Decidim::Volunteering::Offers::QuestionnaireForm.from_model(offer.questionnaire)
          self.questionnaire.responses = offer.questionnaire.questions.map do |question|
            Decidim::Volunteering::Offers::ResponseForm.from_model(Decidim::Forms::Response.new(question:))
          end
          self.languages = current_user&.additional_data&.user_additional_data_languages&.map { |language| LanguageForm.from_model(language) }
        end

        def validate_age
          age = current_user&.additional_data&.age
          return if age.present? && age >= offer.volunteer_age.to_i

          errors.add(:birth_date, :minimum_age, age: offer.volunteer_age)
        end

        # Identity fields are read-only copies of the profile. A failed submit must not replace them
        # with an empty residence card and a blank birth date (WUM-2872).
        def restore_identity_from_profile
          data = current_user&.additional_data
          return if data.blank?

          self.first_name = data.first_name
          self.last_name = data.last_name
          self.pesel = data.pesel
          self.passport_number = data.passport_number
          self.residence_card_number = data.residence_card_number
          self.birth_date = data.birth_date&.to_date
        end

        def validate_position_selection
          return if offer.positions.empty? || offer_positions.compact_blank.any?

          errors.add(:offer_positions, I18n.t("errors.attributes.offer_positions.required"))
        end

        def validate_position_limit
          return if offer_positions.blank?
          return unless offer_positions.compact_blank.count > MAX_POSITIONS_PER_VOLUNTEER

          errors.add(:offer_positions, I18n.t("decidim.volunteering.offers.admin.errors.volunteer.max_positions", max: MAX_POSITIONS_PER_VOLUNTEER))
        end

        def validate_language_selection
          return if languages.compact_blank.any?

          errors.add(:languages, :required)
        end

        def validate_unique_language_selection
          unique_languages = languages.group_by(&:language).select { |_, v| v.size > 1 }.keys.reject(&:nil?)

          return if unique_languages.size == languages.size

          languages.each do |language|
            language.errors.add(:language, :duplicated) if language.language.in?(unique_languages)
          end
        end

        def offer
          @offer ||= Decidim::Volunteering::Offer.find(offer_id)
        end

        def is_adult?
          current_user&.additional_data&.is_adult == true
        end

        def consent_accepted?
          return consent_individual_adult_1.present? && consent_individual_adult_2.present? if is_adult?

          consent_individual_minor_1.present? && consent_individual_minor_2.present?
        end
      end
    end
  end
end
