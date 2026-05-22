# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class KnowledgeBaseForm < Form
        include TranslatableAttributes
        include TranslationsHelper
        include Decidim::Volunteering::MetadataFormAttributes

        alias user current_user

        translatable_attribute :title, String
        translatable_attribute :body, String

        attribute :id, Integer
        attribute :slug, String
        attribute :created_at, DateTime
        attribute :updated_at, DateTime
        attribute :visibility_start_date, Decidim::Attributes::TimeWithZone
        attribute :visibility_end_date, Decidim::Attributes::TimeWithZone
        attribute :decidim_knowledge_base_category_id, Integer
        attribute :faq, String
        attribute :tutorial, Boolean, default: false

        validates :title, translatable_presence: true
        validates :body, translatable_presence: true
        validates :slug, presence: true, length: { maximum: 400 }
        validates :decidim_knowledge_base_category_id, presence: true, if: :faq_blank?

        validate :end_date_after_start_date

        def category
          @category ||= Decidim::Cms::Navigations::KnowledgeCategories.find(decidim_knowledge_base_category_id)
        end

        def organizer_category_selected?
          return false if decidim_knowledge_base_category_id.blank?

          Decidim::Cms::Navigations::KnowledgeCategories::GENERAL_CATEGORIES_O.values.map(&:to_s).include?(@category.general_category) if category.present?
        end

        def types_of_viewers
          Decidim::Cms::Navigations::KnowledgeItem::VIEWERS_OPTIONS.keys.map do |type|
            [
              I18n.t("viewers_types.#{type}", scope: "decidim.admin.knowledge"),
              type
            ]
          end
        end

        def end_date_after_start_date
          if visibility_start_date.present? && visibility_end_date.present? && visibility_end_date <= visibility_start_date
            errors.add(:visibility_end_date, I18n.t("end_date_too_early", scope: "decidim.admin.knowledge"))
          end
        end

        def to_param
          return id if id.present?

          "article-id"
        end

        delegate :blank?, to: :faq, prefix: true
      end
    end
  end
end
