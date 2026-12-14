# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Encrypts the guardian consent email on every profile row.
      # The stored address is kept as it is, including its case. A blank string becomes NULL
      # so the cleanup query still treats an empty address as missing.
      class EncryptProfileGuardianConsentEmail < EncryptProfileAttributes
        def self.step_name
          "guardian_consent_email"
        end

        def self.target_attributes
          UserAdditionalData::GUARDIAN_CONSENT_EMAIL_ATTRIBUTES
        end

        def self.normalize(_attribute, value)
          UserAdditionalData.normalize_address_value(value)
        end
      end
    end
  end
end
