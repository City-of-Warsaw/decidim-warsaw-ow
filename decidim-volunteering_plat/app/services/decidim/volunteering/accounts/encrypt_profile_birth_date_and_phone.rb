# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Encrypts birth date and phone number on every profile row.
      # The stored phone text is kept as it is. A blank string becomes NULL.
      # Birth date is kept as a Date so a second run does not rewrite the ciphertext.
      class EncryptProfileBirthDateAndPhone < EncryptProfileAttributes
        def self.step_name
          "birth_date_and_phone"
        end

        def self.target_attributes
          UserAdditionalData::BIRTH_DATE_AND_PHONE_ATTRIBUTES
        end

        def self.normalize(attribute, value)
          if attribute.to_sym == :birth_date
            UserAdditionalData.normalize_birth_date(value)
          else
            UserAdditionalData.normalize_address_value(value)
          end
        end
      end
    end
  end
end
