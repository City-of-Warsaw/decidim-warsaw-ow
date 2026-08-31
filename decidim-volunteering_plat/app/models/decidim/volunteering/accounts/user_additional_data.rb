module Decidim::Volunteering::Accounts
  class UserAdditionalData < ApplicationRecord
    self.table_name = "decidim_volunteering_user_additional_data"

    include Decidim::HasAttachments
    include Decidim::HasUploadValidations
    include Decidim::VolunteeringPlat::UserHelper

    belongs_to :organization, class_name: "Decidim::Organization", foreign_key: "decidim_organization_id"
    belongs_to :user, class_name: "Decidim::User", foreign_key: "decidim_user_id"
    belongs_to :institution, class_name: "Decidim::Volunteering::Institutions::Institution", foreign_key: "volunteering_institution_id", optional: true

    belongs_to :partner_organization,
               class_name: "Decidim::Volunteering::PartnerOrganization",
               foreign_key: "decidim_volunteering_partner_organization_id",
               optional: true

    has_many :user_additional_data_languages,
             class_name: "Decidim::Volunteering::Accounts::UserAdditionalDataLanguage",
             foreign_key: "decidim_volunteering_user_additional_data_id",
             dependent: :destroy

    has_one_attached :identification_photo
    validates_upload :identification_photo, uploader: Decidim::AvatarUploader

    validates :pesel, uniqueness: true, allow_nil: true, allow_blank: true

    # Update profile data in all user's volunteer applications when profile changes
    after_update :sync_profile_data_to_applications, if: :profile_data_changed?

    # Field migrated indicates whether user account was created during data migration
    # from old platform. It's set to true during migration process, null/false for new users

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

    # Encrypt MFA code using Rails secret
    def encrypt_mfa(code)
      return nil if code.nil?

      crypt = ActiveSupport::MessageEncryptor.new(
        Rails.application.secret_key_base[0..31],
        cipher: 'aes-256-gcm'
      )
      crypt.encrypt_and_sign(code)
    end

    # Decrypt MFA code
    def decrypt_mfa(encrypted_code)
      return nil if encrypted_code.nil?

      crypt = ActiveSupport::MessageEncryptor.new(
        Rails.application.secret_key_base[0..31],
        cipher: 'aes-256-gcm'
      )
      crypt.decrypt_and_verify(encrypted_code)
    rescue ActiveSupport::MessageEncryptor::InvalidMessage
      nil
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

      # Update all user's offer applications with the changed data
      if update_attributes.any?
        Decidim::Volunteering::Offers::OfferApplication
          .where(decidim_user_id: user.id)
          .update_all(update_attributes)
      end
    end
  end
end
