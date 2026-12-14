# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      class News < ApplicationRecord
        self.table_name = "decidim_volunteering_news"

        include Decidim::HasUploadValidations
        include Decidim::Loggable
        include Decidim::Publicable
        include Decidim::TranslatableResource
        include Decidim::TranslatableAttributes
        include Decidim::Searchable
        include Decidim::FilterableResource
        include Decidim::Volunteering::Ransackable
        include Decidim::VolunteeringPlat::Archivable
        include Decidim::VolunteeringPlat::PaperTrailSnapshot
        include Decidim::VolunteeringPlat::SoftDeletable

        HIGHLIGHT_POSITIONS = [1, 2, 3].freeze

        # PaperTrail 16 allows has_paper_trail only once. Decidim::Traceable
        # would install a second call, so versioning is configured here.
        has_paper_trail limit: 1, on: [:update], ignore: [:status, :highlight_position], meta: {
          additional_data: ->(record) { record.papertrail_associations_snapshot }
        }

        belongs_to :author, class_name: "Decidim::User", foreign_key: "decidim_author_id"
        belongs_to :organization, class_name: "Decidim::Organization", foreign_key: "decidim_organization_id"

        has_one_attached :featured_image
        validates_upload :featured_image, uploader: Decidim::FeaturedImageUploader

        scope :sort_by_publish_date, ->(dir = :asc) { order(:published_at => dir) }
        scope :active, -> { status_active }
        scope :archived, -> { status_archived }
        scope :deleted, -> { status_deleted }
        scope :highlighted, -> { where.not(highlight_position: nil).order(:highlight_position) }

        enum :status, { active: "active", archived: "archived", deleted: "deleted" }, prefix: true

        translatable_fields :title, :body

        validates :highlight_position, inclusion: { in: HIGHLIGHT_POSITIONS }, allow_nil: true
        validates :highlight_position, uniqueness: { scope: :decidim_organization_id }, allow_nil: true

        # Drafts may reserve a position. Unpublishing, archiving or moving to trash
        # must free it so another article can take the slot.
        before_save :clear_highlight_position_if_unavailable, if: :persisted?

        def highlighted?
          highlight_position.present?
        end

        def publicly_highlighted?
          highlighted? && published? && status_active? && currently_visible?
        end

        def currently_visible?
          (visibility_start_date.blank? || visibility_start_date <= Time.current) &&
            (visibility_end_date.blank? || visibility_end_date >= Time.current)
        end

        def published?
          published_at.present?
        end

        def presenter
          Decidim::Volunteering::News::NewsPresenter.new(self)
        end

        def self.slug_format
          /\A[a-zA-Z]+[a-zA-Z0-9-]+\z/
        end

        def self.log_presenter_class_for(_log)
          Decidim::Volunteering::News::AdminLog::NewsPresenter
        end

        searchable_fields({
                            organization_id: :decidim_organization_id,
                            A: :title,
                            D: :description,
                            datetime: :created_at,
                            index_on_create: -> { true },
                            index_on_update: ->(news) { news.status_active? },
                          })

        [:title, :body].each { |column| ransacker_i18n(column) }

        ransack_alias :search_text, :title_or_body

        private

        def clear_highlight_position_if_unavailable
          return if highlight_position.blank?

          self.highlight_position = nil if becoming_unavailable_for_highlight?
        end

        def becoming_unavailable_for_highlight?
          leaving_active_status? || unpublishing?
        end

        def leaving_active_status?
          will_save_change_to_status? && status != "active"
        end

        def unpublishing?
          will_save_change_to_published_at? && published_at.blank? && published_at_was.present?
        end
      end
    end
  end
end
