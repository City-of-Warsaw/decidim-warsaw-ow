# frozen_string_literal: true

# Release 1.4 moved config.load_defaults from 6.1 to 8.1. That changed how message
# verifier keys are derived (PBKDF2-SHA1 -> PBKDF2-SHA256) and how payloads are
# serialized (Marshal -> JSON). Active Storage URLs signed before the upgrade are
# stored permanently in rich text content (news, knowledge base) and in sent e-mails,
# e.g. /rails/active_storage/blobs/redirect/<signed id>/image.png, and Rails 8.1
# rejects them with 404. This fallback accepts the legacy format for verification
# only. New URLs are still generated with the current settings.
Rails.application.message_verifiers.rotate do |salt|
  next unless salt == "ActiveStorage"

  {
    secret_generator: lambda { |legacy_salt|
      ActiveSupport::KeyGenerator.new(Rails.application.secret_key_base, iterations: 1000, hash_digest_class: OpenSSL::Digest::SHA1)
                                 .generate_key(legacy_salt)
    },
    digest: "SHA1",
    serializer: :marshal,
    use_message_serializer_for_metadata: false
  }
end
