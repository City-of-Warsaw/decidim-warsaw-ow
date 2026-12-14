# frozen_string_literal: true

module Decidim
  module Repository
    class File < ApplicationRecord
      self.table_name = "decidim_repository_files"

      MAX_MULTIPLE_UPLOADS_FILE = 10

      include Decidim::FilterableResource

      def self.ransackable_attributes(_auth_object = nil)
        authorizable_ransackable_attributes
      end

      def self.ransackable_associations(_auth_object = nil)
        authorizable_ransackable_associations
      end
      include Decidim::HasUploadValidations
      include Decidim::Loggable
      include Decidim::Searchable
      include Decidim::Traceable
      include Decidim::TranslatableResource

      validate :correct_file_size

      has_one_attached :file
      validates_upload :file, uploader: Decidim::Repository::RepositoryFileUploader

      belongs_to :folder,
                 foreign_key: :decidim_repository_folder_id,
                 class_name: "Decidim::Repository::Folder",
                 optional: true
      belongs_to :user,
                 foreign_key: :decidim_user_id,
                 class_name: "Decidim::User"
      belongs_to :organization,
                 foreign_key: :decidim_organization_id,
                 class_name: "Decidim::Organization"

      scope :alphabetical, ->(dir = :asc) { order(:title => dir) }
      scope :with_attachment, -> { 
        joins("INNER JOIN active_storage_attachments ON active_storage_attachments.record_id = decidim_repository_files.id AND active_storage_attachments.record_type = 'Decidim::Repository::File' AND active_storage_attachments.name = 'file'")
          .joins("INNER JOIN active_storage_blobs ON active_storage_blobs.id = active_storage_attachments.blob_id")
      }

      def acceptable_types
        Decidim::OrganizationSettings.for(organization).upload_allowed_content_types_admin
      end

      def correct_content_type_file
        return unless file.attached?

        errors.add(:file, :invalid_file_content_type, valid_content_types: acceptable_types.join(", ")) unless with_acceptable_content_type?
      end

      def context
        :admin
      end

      def correct_file_size
        return unless file.attached?

        errors.add(:file, :empty_file) if file.byte_size.zero?
      end

      def video?
        file.video?
      end

      def image?
        file.image?
      end

      def with_acceptable_content_type?
        return unless file.attached?

        acceptable_types.any? do |item|
          item = Regexp.quote(item) if item.class != Regexp
          file.content_type =~ /#{item}/
        end
      end

      def self.log_presenter_class_for(_log)
        Decidim::Repository::AdminLog::FilePresenter
      end

      translatable_fields :description, :alt, :copyright

      searchable_fields({
                          organization_id: :decidim_organization_id,
                          A: :title,
                          B: :description,
                          datetime: :created_at,
                          index_on_create: ->(_file) { true },
                          index_on_update: ->(_file) { true }
                        })

      [:description].each { |column| ransacker_i18n(column) }

      # Ransacker for content type filtering
      ransacker :content_type_eq do |parent|
        Arel::Nodes::SqlLiteral.new("active_storage_blobs.content_type")
      end

      # Alternative ransacker that might work better
      ransacker :content_type_cont do |parent|
        Arel::Nodes::SqlLiteral.new("active_storage_blobs.content_type")
      end

      # More explicit ransacker using Arel
      ransacker :content_type_matches do |parent|
        Arel::Nodes::SqlLiteral.new("active_storage_blobs.content_type")
      end
    end
  end
end
