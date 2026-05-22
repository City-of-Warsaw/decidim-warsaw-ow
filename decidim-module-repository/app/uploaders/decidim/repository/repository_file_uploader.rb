# frozen_string_literal: true

module Decidim
  module Repository
    class RepositoryFileUploader < Decidim::AttachmentUploader

      set_variants do
        {
          thumb: { resize_to_fit: [200, nil], format: :webp },
          medium: { resize_to_fit: [600, nil], format: :webp },
          big: { resize_to_fit: [1000, nil], format: :webp }
        }
      end
    end
  end
end
