# frozen_string_literal: true

module Decidim::Bulletin
  class EmailServer < ApplicationRecord
    self.table_name = "decidim_bulletin_email_servers"

    include Decidim::Loggable

    belongs_to :organization, foreign_key: "decidim_organization_id", class_name: "Decidim::Organization"

    # Encrypt the password field
    def password
      return nil if encrypted_password.blank?

      begin
        Decidim::AttributeEncryptor.decrypt(encrypted_password)
      rescue ActiveSupport::MessageEncryptor::InvalidMessage, ActiveSupport::MessageVerifier::InvalidSignature
        nil
      end
    end

    def password=(value)
      self.encrypted_password = if value.present?
                                  Decidim::AttributeEncryptor.encrypt(value)
                                else
                                  nil
                                end
    end

    # Ensure password is never returned in logs or serialization
    def as_json(options = {})
      super(options).except("encrypted_password")
    end

    def to_json(options = {})
      as_json(options).to_json
    end

    def self.log_presenter_class_for(_log)
      Decidim::Bulletin::AdminLog::EmailServerPresenter
    end
  end
end
