module Decidim::RestApi
  class ApiKey < ApplicationRecord
    validates :token_digest, presence: true, uniqueness: true
    validates :issued_to, presence: true

    scope :active, -> { where(active: true) }

    def update_last_used_at!
      update!(last_used_at: Time.current)
    end

    def self.generate_for!(issued_to:)
      raw_token = SecureRandom.hex(32)

      record = create!(
        issued_to:,
        token_digest: Digest::SHA256.hexdigest(raw_token)
      )

      [record, raw_token]
    end

    def self.authenticate(raw_token)
      digest = Digest::SHA256.hexdigest(raw_token)
      active.find_by(token_digest: digest)
    end
  end
end
