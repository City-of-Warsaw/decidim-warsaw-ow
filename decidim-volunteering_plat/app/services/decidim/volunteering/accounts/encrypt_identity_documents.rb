# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Encrypts PESEL, passport and residence card on every profile row.
      class EncryptIdentityDocuments < EncryptProfileAttributes
        def self.step_name
          "documents"
        end

        def self.target_attributes
          UserAdditionalData::IDENTITY_DOCUMENT_ATTRIBUTES
        end

        def self.normalize(attribute, value)
          UserAdditionalData.normalize_identity_document(attribute, value)
        end
      end
    end
  end
end
