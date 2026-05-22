# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      class News < ApplicationRecord
        self.table_name = "decidim_volunteering_news"

        include Decidim::HasUploadValidations
        include Decidim::Loggable
        include Decidim::Publicable
        include Decidim::Traceable
        include Decidim::TranslatableResource
        include Decidim::TranslatableAttributes
        include Decidim::Searchable
        include Decidim::FilterableResource
        include Decidim::VolunteeringPlat::Archivable
        include Decidim::VolunteeringPlat::PaperTrailSnapshot
        include Decidim::VolunteeringPlat::SoftDeletable

        has_paper_trail limit: 1, on: [:update], ignore: [:status], meta: {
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

        enum status: { active: "active", archived: "archived", deleted: "deleted" }, _prefix: true

        translatable_fields :title, :body

        def published?
          published_at.present?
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
      end
    end
  end
end
