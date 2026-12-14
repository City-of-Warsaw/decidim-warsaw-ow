module Decidim::Volunteering::Accounts
  class UserAdditionalData < ApplicationRecord
    self.table_name = "decidim_volunteering_user_additional_data"

    include Decidim::HasAttachments
    include Decidim::HasUploadValidations
    include Decidim::VolunteeringPlat::UserHelper
    include Decidim::Volunteering::Ransackable

    belongs_to :organization, class_name: "Decidim::Organization", foreign_key: "decidim_organization_id"
    belongs_to :user, class_name: "Decidim::User", foreign_key: "decidim_user_id"
    belongs_to :institution, class_name: "Decidim::Volunteering::Institutions::Institution", foreign_key: "volunteering_institution_id", optional: true

    belongs_to :partner_organization,
               class_name: "Decidim::Volunteering::PartnerOrganization",
               foreign_key: "decidim_volunteering_partner_organization_id",
               optional: true

    has_many :profile_name_blind_indexes,
             class_name: "Decidim::Volunteering::Accounts::ProfileNameBlindIndex",
             foreign_key: "decidim_volunteering_user_additional_data_id",
             dependent: :delete_all

    has_many :user_additional_data_languages,
             class_name: "Decidim::Volunteering::Accounts::UserAdditionalDataLanguage",
             foreign_key: "decidim_volunteering_user_additional_data_id",
             dependent: :destroy

    has_one_attached :identification_photo
    validates_upload :identification_photo, uploader: Decidim::AvatarUploader

    # Deterministic so uniqueness and exact lookups keep working during and after backfill.
    encrypts :pesel, deterministic: true
    encrypts :passport_number, deterministic: true
    encrypts :residence_card_number, deterministic: true

    # Address is not used in SQL filters or sorting, so each write gets a fresh initialization vector.
    encrypts :street_name
    encrypts :building_no
    encrypts :apartment_no
    encrypts :postal_code
    encrypts :city

    # The column is text so the ciphertext fits. Declaring the date type first makes the
    # encryption decorator cast decrypted and legacy plaintext values back to Date.
    attribute :birth_date, :date
    encrypts :birth_date
    encrypts :phone_number
    encrypts :guardian_consent_email
    encrypts :first_name, :last_name

    # Normalization stays off the attribute type. Rails `normalizes` wraps the encrypted type and
    # drops the plaintext value from extended queries, so legacy rows would no longer match.
    before_validation :normalize_identity_documents
    before_validation :normalize_address_fields
    before_validation :normalize_birth_date_and_phone
    before_validation :normalize_guardian_consent_email
    before_validation :normalize_profile_names
    after_save :refresh_profile_name_blind_index, if: :refresh_profile_name_blind_index?

    validates :pesel, uniqueness: true, allow_nil: true, allow_blank: true

    # Update profile data in all user's volunteer applications when profile changes
    after_update :sync_profile_data_to_applications, if: :profile_data_changed?

    # Field migrated indicates whether user account was created during data migration
    # from old platform. It's set to true during migration process, null/false for new users

    IDENTITY_DOCUMENT_ATTRIBUTES = %i[pesel passport_number residence_card_number].freeze
    ADDRESS_ATTRIBUTES = %i[street_name building_no apartment_no postal_code city].freeze
    BIRTH_DATE_AND_PHONE_ATTRIBUTES = %i[birth_date phone_number].freeze
    GUARDIAN_CONSENT_EMAIL_ATTRIBUTES = %i[guardian_consent_email].freeze
    PROFILE_NAME_ATTRIBUTES = %i[first_name last_name].freeze

    def self.ransackable_attributes(_auth_object = nil)
      super.grep_v(/\A(?:phone_number|guardian_consent_email|first_name|last_name)\z/)
    end

    # Passport and residence card numbers are stored in upper case so lookups match either spelling.
    def self.normalize_identity_document(attribute, value)
      stripped = value.to_s.strip
      return if stripped.blank?

      attribute.to_sym == :pesel ? stripped : stripped.upcase
    end

    # Blank address text is stored as NULL. Any other value is kept, including its original case.
    def self.normalize_address_value(value)
      return if value.nil?

      text = value.to_s
      text.blank? ? nil : text
    end

    # A blank birth date is stored as NULL. Any other value stays a Date so a second
    # backfill does not treat the decrypted date as a new string.
    def self.normalize_birth_date(value)
      return if value.blank?

      value.to_date
    end

    def normalize_identity_documents
      self.pesel = self.class.normalize_identity_document(:pesel, pesel)
      self.passport_number = self.class.normalize_identity_document(:passport_number, passport_number)
      self.residence_card_number = self.class.normalize_identity_document(:residence_card_number, residence_card_number)
    end

    def normalize_address_fields
      self.class::ADDRESS_ATTRIBUTES.each do |attribute|
        value = public_send(attribute)
        normalized = self.class.normalize_address_value(value)
        next if normalized == value

        public_send("#{attribute}=", normalized)
      end
    end

    def normalize_birth_date_and_phone
      normalized_date = self.class.normalize_birth_date(birth_date)
      self.birth_date = normalized_date unless normalized_date == birth_date

      normalized_phone = self.class.normalize_address_value(phone_number)
      self.phone_number = normalized_phone unless normalized_phone == phone_number
    end

    def normalize_guardian_consent_email
      normalized = self.class.normalize_address_value(guardian_consent_email)
      self.guardian_consent_email = normalized unless normalized == guardian_consent_email
    end

    def normalize_profile_names
      self.class::PROFILE_NAME_ATTRIBUTES.each do |attribute|
        value = public_send(attribute)
        normalized = self.class.normalize_address_value(value)
        next if normalized == value

        public_send("#{attribute}=", normalized)
      end
    end

    def refresh_profile_name_blind_index?
      previously_new_record? || saved_change_to_first_name? || saved_change_to_last_name?
    end

    def refresh_profile_name_blind_index
      ProfileNameBlindIndex.rebuild_for(self)
    end

    def age
      return nil if birth_date.blank?

      calculated_age = Decidim::VolunteeringPlat::PeselService.new.extract_birth_date_from_pesel(pesel)

      return calculate_age(calculated_age) if pesel.present? && calculated_age

      calculate_age(birth_date)
    end

    def migrated?
      migrated == true
    end

    def full_name
      "#{first_name} #{last_name}"
    end

    def user_personal_data_complete?
      first_name.present? &&
        last_name.present? &&
        birth_date.present? &&
        street_name.present? &&
        building_no.present? &&
        postal_code.present? &&
        phone_number.present? &&
        (pesel.present? || passport_number.present? || residence_card_number.present?) &&
        city.present?
    end

    def languages
      user_additional_data_languages
    end

    def guardian_consent_confirmed?
      guardian_consent_confirmation_date.present?
    end

    def guardian_consent_pending?
      !is_adult && guardian_consent_email.present? && !guardian_consent_confirmed?
    end

    def wants_messaging_email_notifications?
      messaging_email_notifications_enabled
    end

    # MFA Methods

    # Check if user is eligible for MFA (volunteers, organizers, partners - NOT admins or AD users)
    def eligible_for_multi_factor_auth?
      return false if user.nil?
      return false if user.admin?
      return false if user.managed? # AD/LDAP managed users

      user.volunteer? || user.organizer? || user.partner?
    end

    # Check if user is currently locked out from MFA attempts
    def mfa_locked?
      mfa_locked_until.present? && mfa_locked_until > Time.current
    end

    # Lock user after too many failed MFA attempts
    def lock_mfa_access!
      lockout_duration = ENV.fetch("MFA_LOCKOUT_DURATION", "900").to_i # 15 minutes default
      update!(
        mfa_locked_until: Time.current + lockout_duration.seconds,
        mfa_failed_attempts: 0
      )
    end

    # Increment failed MFA attempts
    def increment_mfa_failed_attempts!
      max_attempts = ENV.fetch("MFA_MAX_ATTEMPTS", "3").to_i
      new_count = mfa_failed_attempts + 1

      if new_count >= max_attempts
        lock_mfa_access!
      else
        update!(mfa_failed_attempts: new_count)
      end
    end

    # Reset MFA attempts after successful verification
    def reset_mfa_attempts!
      update!(mfa_failed_attempts: 0, mfa_locked_until: nil)
    end

    # Check if MFA code is still valid (not expired)
    def mfa_valid?
      return false if mfa_sent_at.blank?

      validity_period = ENV.fetch("MFA_CODE_VALIDITY", "300").to_i # 5 minutes default
      mfa_sent_at > (Time.current - validity_period.seconds)
    end

    # Generate and store new MFA code
    def generate_mfa_code!
      code_length = ENV.fetch("MFA_CODE_LENGTH", "6").to_i
      new_code = SecureRandom.random_number(10 ** code_length).to_s.rjust(code_length, '0')

      # Simple encryption using Rails secret_key_base
      encrypted_code = encrypt_mfa(new_code)

      update!(
        mfa_secret_encrypted: encrypted_code,
        mfa_sent_at: Time.current
      )

      new_code
    end

    # Verify provided MFA code (with lockout tracking for login)
    def verify_mfa_code(code)
      return false if mfa_locked?
      return false unless mfa_valid?
      return false if mfa_secret_encrypted.blank?

      decrypted_secret = decrypt_mfa(mfa_secret_encrypted)

      if decrypted_secret == code
        reset_mfa_attempts!
        true
      else
        increment_mfa_failed_attempts!
        false
      end
    end

    # Verify provided MFA code without lockout tracking (for MFA activation)
    def verify_mfa_code_without_lockout(code)
      return false unless mfa_valid?
      return false if mfa_secret_encrypted.blank?

      decrypted_secret = decrypt_mfa(mfa_secret_encrypted)
      decrypted_secret == code
    end

    # Check if should show MFA promotion popup
    def should_show_mfa_promotion?
      return false unless eligible_for_multi_factor_auth?
      return false if mfa_enabled?
      return false if mfa_promotion_dismissed_at.present?
      return false if mfa_remind_later_at.present? && mfa_remind_later_at > 30.days.ago

      true
    end

    # Dismiss MFA promotion permanently
    def dismiss_mfa_promotion!
      update!(mfa_promotion_dismissed_at: Time.current)
    end

    # Postpone MFA promotion for 30 days
    def remind_mfa_later!
      update!(mfa_remind_later_at: Time.current)
    end

    # Enable MFA for user
    def enable_multi_factor_auth!
      update!(mfa_enabled: true)
    end

    # Disable MFA for user (admin action or user with password confirmation)
    def disable_multi_factor_auth!
      update!(
        mfa_enabled: false,
        mfa_secret_encrypted: nil,
        mfa_sent_at: nil,
        mfa_failed_attempts: 0,
        mfa_locked_until: nil
      )
    end

    # Time remaining for MFA code validity
    def mfa_time_remaining
      return 0 if mfa_sent_at.blank?

      validity_period = ENV.fetch("MFA_CODE_VALIDITY", "300").to_i
      expiry_time = mfa_sent_at + validity_period.seconds
      remaining = expiry_time - Time.current

      [remaining.to_i, 0].max
    end

    # Time remaining for lockout
    def mfa_lockout_time_remaining
      return 0 unless mfa_locked?

      (mfa_locked_until - Time.current).to_i
    end

    private

    # Encrypt MFA code using Rails secret.
    # Digest and serializer stay pinned to the Rails 7.2 defaults so existing
    # mfa_secret_encrypted values still decrypt after load_defaults 8.1.
    def encrypt_mfa(code)
      return nil if code.nil?

      mfa_encryptor.encrypt_and_sign(code)
    end

    # Decrypt MFA code
    def decrypt_mfa(encrypted_code)
      return nil if encrypted_code.nil?

      mfa_encryptor.decrypt_and_verify(encrypted_code)
    rescue ActiveSupport::MessageEncryptor::InvalidMessage
      nil
    end

    def mfa_encryptor
      ActiveSupport::MessageEncryptor.new(
        Rails.application.secret_key_base[0..31],
        cipher: "aes-256-gcm",
        digest: "SHA256",
        serializer: :json_allow_marshal
      )
    end

    # Check if any profile data that should be synchronized to applications has changed
    def profile_data_changed?
      saved_change_to_first_name? ||
        saved_change_to_last_name? ||
        saved_change_to_birth_date? ||
        saved_change_to_pesel? ||
        saved_change_to_passport_number? ||
        saved_change_to_residence_card_number?
    end

    # Synchronize profile data to all user's volunteer applications when it changes
    def sync_profile_data_to_applications
      return unless user.present?

      # Prepare update attributes hash with only the fields that are present in OfferApplication
      update_attributes = {}

      # Basic personal data
      update_attributes[:first_name] = first_name if saved_change_to_first_name?
      update_attributes[:last_name] = last_name if saved_change_to_last_name?
      update_attributes[:birth_date] = birth_date if saved_change_to_birth_date?

      # Identity documents - only update if this specific field changed
      update_attributes[:pesel] = pesel if saved_change_to_pesel?
      update_attributes[:passport_number] = passport_number if saved_change_to_passport_number?
      update_attributes[:residence_card_number] = residence_card_number if saved_change_to_residence_card_number?

      # update! encrypts the copied columns and refreshes the name index. update_all would store plaintext.
      return if update_attributes.empty?

      update_attributes[:birth_date] = birth_date&.to_s if update_attributes.key?(:birth_date)

      Decidim::Volunteering::Offers::OfferApplication
        .where(decidim_user_id: user.id)
        .find_each do |application|
          application.update!(update_attributes)
        end
    end
  end
end
