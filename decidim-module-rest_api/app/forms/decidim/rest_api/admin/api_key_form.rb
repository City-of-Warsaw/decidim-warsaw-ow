# frozen_string_literal: true

module Decidim
  module RestApi
    module Admin
      class ApiKeyForm < Decidim::Form

        attribute :token, String, default: -> { SecureRandom.hex(32) }
        attribute :issued_to, String
        attribute :email, String
        attribute :active, Boolean, default: true

        validates :issued_to, presence: true
        validates :email, presence: true, "valid_email2/email": { disposable: true }, unless: :persisted?
        validate :token_uniqueness

        private

        def token_uniqueness
          return if persisted?

          token_digest = Digest::SHA256.hexdigest(token)
          errors.add(:token, :taken) if ApiKey.exists?(token_digest:)
        end
      end
    end
  end
end
