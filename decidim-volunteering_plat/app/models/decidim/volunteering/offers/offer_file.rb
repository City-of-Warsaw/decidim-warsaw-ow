module Decidim
  module Volunteering
    module Offers
      class OfferFile < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_files"

        include Decidim::HasUploadValidations
        include Decidim::Traceable
        include Decidim::FilterableResource
        include Decidim::Volunteering::Ransackable
        include Decidim::Loggable

        validate :correct_file_size

        has_one_attached :offer_file
        validates_upload :offer_file, uploader: Decidim::AttachmentUploader

        belongs_to :user, class_name: "Decidim::User", foreign_key: :decidim_user_id
        belongs_to :catalog, class_name: "Decidim::Volunteering::Offers::OfferCatalog", foreign_key: :decidim_volunteering_catalog_id, optional: true
        belongs_to :offer, class_name: "Decidim::Volunteering::Offer", foreign_key: :decidim_volunteering_offer_id
        belongs_to :organization, class_name: "Decidim::Organization", foreign_key: :decidim_organization_id

        ALLOWED_SORT_DIRECTIONS = %w[asc desc ASC DESC].freeze

        scope :sort_by_name, ->(dir = :asc) { order(name: dir) }
        scope :sort_by_catalog, lambda { |dir = :asc|
          safe_dir = ALLOWED_SORT_DIRECTIONS.include?(dir.to_s) ? dir.to_s.upcase : "ASC"
          joins(:catalog).order(Arel.sql("decidim_volunteering_offer_catalogs.name #{safe_dir}"))
        }
        scope :sort_by_user, lambda { |dir = :asc|
          safe_dir = ALLOWED_SORT_DIRECTIONS.include?(dir.to_s) ? dir.to_s.upcase : "ASC"
          joins(:user).order(Arel.sql("decidim_users.name #{safe_dir}"))
        }
        scope :sort_by_share, ->(dir = :asc) { order(share: dir) }
        scope :sort_by_created_at, ->(dir = :asc) { order(created_at: dir) }

        def correct_file_size
          return unless offer_file.attached?

          errors.add(:offer_file, :empty_file) if offer_file.byte_size.zero?

          max_file_size_in_b = Decidim::OrganizationSettings.for(organization).upload_maximum_file_size
          max_file_size_in_mb = (max_file_size_in_b.to_f / 1.megabyte).round(2)
          errors.add(:offer_file, :file_too_big, max_file_size: max_file_size_in_mb) if offer_file.byte_size > max_file_size_in_b
        end

        def inherited_sharing?
          catalog&.restricted_sharing?
        end

        def inherited_share
          return catalog.share if catalog.present?

          share
        end

        def shared_to_all?
          inherited_share["share"] == Enums::OfferRepositoryShareOption::ALL
        end

        def shared_to_narrow?
          inherited_share["share"] == Enums::OfferRepositoryShareOption::NARROW
        end

        def shared_position_ids
          inherited_share["position_ids"]&.map(&:to_i) || []
        end

        def shared_task_team_ids
          inherited_share["task_team_ids"]&.map(&:to_i) || []
        end

        def shared_offer_tag_ids
          inherited_share["offer_tag_ids"]&.map(&:to_i) || []
        end

        def private?
          inherited_share["share"] == Enums::OfferRepositoryShareOption::NONE
        end

        def self.log_presenter_class_for(_log)
          Decidim::Volunteering::Offers::AdminLog::OfferFilePresenter
        end
      end
    end
  end
end
