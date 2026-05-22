# frozen_string_literal: true

module Decidim
  module Volunteering
    class InstitutionLogoUploader < Decidim::AvatarUploader

      set_variants do
        {
          profile: { resize_to_fill: [100, 100] }
        }
      end

      def extension_allowlist
        %w(jpg jpeg png webp)
      end
    end
  end
end
