# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Encrypts the address on every profile row. Encryption is non-deterministic,
      # so the stored text is kept as it is and only a blank string becomes NULL.
      class EncryptProfileAddress < EncryptProfileAttributes
        def self.step_name
          "address"
        end

        def self.target_attributes
          UserAdditionalData::ADDRESS_ATTRIBUTES
        end

        def self.normalize(_attribute, value)
          UserAdditionalData.normalize_address_value(value)
        end
      end
    end
  end
end
