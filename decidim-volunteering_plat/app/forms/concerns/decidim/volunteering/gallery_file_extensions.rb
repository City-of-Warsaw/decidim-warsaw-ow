# frozen_string_literal: true

module Decidim
  module Volunteering
    # WUM-2854: Decidim shows images in the gallery and other files in the attachments, whatever section they were
    # added in. The organization's allowed formats are split by type, so files no longer move between sections.
    # Used by the event and offer forms. Decision recorded in WUM-2854.
    module GalleryFileExtensions
      extend ActiveSupport::Concern

      included do
        validate :validate_file_extensions
      end

      class_methods do
        def gallery_extensions(organization)
          Decidim.organization_settings(organization).upload_allowed_file_extensions_image
        end

        def attachment_extensions(organization)
          settings = Decidim.organization_settings(organization)
          settings.upload_allowed_file_extensions - settings.upload_allowed_file_extensions_image
        end
      end

      def validate_file_extensions
        { add_photos: self.class.gallery_extensions(current_organization),
          add_documents: self.class.attachment_extensions(current_organization) }.each do |field, extensions|
          files = public_send(field)
          files = files.values if files.is_a?(Hash)
          next if Array(files).compact_blank.all? { |file| allowed_extension?(file, extensions) }

          errors.add(field, I18n.t("decidim.forms.upload.labels.validation_error"))
        end
      end

      private

      def allowed_extension?(file, extensions)
        signed_id = file.is_a?(Hash) ? (file[:file] || file["file"]) : file
        blob = ActiveStorage::Blob.find_signed(signed_id) if signed_id.is_a?(String)
        # Files already attached (resent on edit) are kept, so existing records with other formats can still be saved.
        blob.blank? || blob.attachments.exists? || extensions.include?(blob.filename.extension.to_s.downcase)
      end
    end
  end
end
