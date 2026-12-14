# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class KnowledgeItem < ApplicationRecord
        self.table_name = "decidim_knowledge_base"

        include Decidim::HasUploadValidations
        include Decidim::TranslatableResource
        include Decidim::VolunteeringPlat::Archivable
        include Decidim::VolunteeringPlat::PaperTrailSnapshot
        include Decidim::VolunteeringPlat::SoftDeletable

        # PaperTrail 16 allows has_paper_trail only once. Decidim::Traceable
        # would install a second call, so versioning is configured here.
        has_paper_trail limit: 1, on: [:update], ignore: [:status], meta: {
          additional_data: ->(record) { record.papertrail_associations_snapshot }
        }

        VIEWERS_OPTIONS = { organizers: :organizers, volunteers: :volunteers }.freeze
        MAIN_CATEGORIES_OPTIONS = { faq: :faq, volunteer_organization: :volunteer_organization, legal: :legal, workers: :workers, school: :school, idea: :idea }.freeze
        PRIVATE_OPTIONS = { true: true, false: false }.freeze

        translatable_fields :title, :body

        validates :title, :body, :slug, :viewers, presence: true
        validates :slug, uniqueness: { scope: :decidim_organization_id }
        validates :private, inclusion: { in: [true, false] }

        belongs_to :organization,
                   foreign_key: "decidim_organization_id",
                   class_name: "Decidim::Organization"

        belongs_to :user,
                   foreign_key: "decidim_user_id",
                   class_name: "Decidim::User"

        belongs_to :knowledge_base_category,
                   foreign_key: "decidim_knowledge_base_category_id",
                   class_name: "Decidim::Cms::Navigations::KnowledgeCategories",
                   optional: true

        def papertrail_associations_snapshot_attributes
          {
            category_id: previous.decidim_knowledge_base_category_id
          }
        end

        def visible_to_public?
          return false if private?
          return false if archived?
          return false if deleted?

          current_time = Time.current

          if visibility_start_date.present? && visibility_end_date.present?
            visibility_start_date <= current_time && current_time <= visibility_end_date
          elsif visibility_start_date.present?
            visibility_start_date <= current_time
          elsif visibility_end_date.present?
            current_time <= visibility_end_date
          else
            true
          end
        end

        def visible_to_admin?
          return false if archived?
          return false if deleted?
          true
        end

        def private?
          private == true
        end

        def archived?
          status == "archived"
        end

        def deleted?
          status == "deleted"
        end

        scope :sort_by_publish_date, ->(dir = :asc) { order(:created_at => dir) }

        scope :active, -> { status_active }
        scope :archived, -> { status_archived }
        scope :deleted, -> { status_deleted }

        enum :status, { active: "active", archived: "archived", deleted: "deleted" }, prefix: true

        default_scope { order(position: :asc) }
      end
    end
  end
end
