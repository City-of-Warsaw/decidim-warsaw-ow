# frozen_string_literal: true

# Configure which attachments should have permanent (cacheable) URLs
# versus temporary (private) URLs with expiration

# List of attachment names that should be PUBLIC (permanent URLs, cacheable)
PUBLIC_ATTACHMENTS = %w(
  event_image
  featured_image
  logo
  file
  image
  meta_image
).freeze

# Module to override URL generation for public attachments
module ActiveStoragePublicUrls
  # Override URL generation to control expiration
  def url(expires_in: ActiveStorage.service_urls_expire_in, disposition: :inline, filename: nil, **options)
    # Check metadata flag set during attachment (fast, no DB query)
    if metadata['public_attachment'] == true
      expires_in = nil
    end

    super(expires_in: expires_in, disposition: disposition, filename: filename, **options)
  end
end

# Callback to mark public attachments in metadata when attached
module MarkPublicAttachments
  def attach(*attachables)
    super.tap do
      # After attaching, mark blob as public if attachment name is in PUBLIC_ATTACHMENTS
      # Only update if blob is persisted (not a new record) to avoid errors with variants
      if PUBLIC_ATTACHMENTS.include?(name.to_s) && blob.present? && blob.persisted?
        blob.update_column(:metadata, blob.metadata.merge('public_attachment' => true))
      end
    end
  end
end

Rails.application.config.to_prepare do
  # Apply URL override to Blob
  ActiveStorage::Blob.prepend(ActiveStoragePublicUrls)

  # Apply marking logic to Attached::One (has_one_attached)
  ActiveStorage::Attached::One.prepend(MarkPublicAttachments)
end
