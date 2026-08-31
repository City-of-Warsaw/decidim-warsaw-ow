# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module Admin
        class NewsForm < Decidim::Form
          include Decidim::HasUploadValidations
          include TranslatableAttributes
          include Decidim::Volunteering::MetadataFormAttributes

          translatable_attribute :title, String
          translatable_attribute :body, String
          translatable_attribute :lead, String
          attribute :slug, String
          attribute :visibility_start_date, Decidim::Attributes::TimeWithZone
          attribute :visibility_end_date, Decidim::Attributes::TimeWithZone

          attribute :featured_image
          attribute :remove_featured_image, Boolean, default: false

          validates :title, :body, :lead, translatable_presence: true
          validates :slug, presence: true, length: { maximum: 400 }, format: { with: Decidim::Volunteering::News::News.slug_format }
          validates :featured_image, passthru: { to: Decidim::Volunteering::News::News }

          validate :unique_slug
          validate :validate_dates
          validate :featured_image

          def featured_image_selected
            errors.add(:featured_image, :required) if featured_image.blank?
          end

          def validate_dates
            return if visibility_start_date.blank? || visibility_end_date.blank?

            if visibility_start_date >= visibility_end_date
              errors.add(:visibility_start_date, I18n.t("decidim.admin.news.form.news_start_date_greater_than_news_end_date"))
              errors.add(:visibility_end_date, I18n.t("decidim.admin.news.form.news_end_date_lower_than_news_start_date"))
            end
          end

          def unique_slug
            return unless Decidim::Volunteering::News::News
                            .where(slug:)
                            .where.not(id: context[:news_id])
                            .any?

            errors.add(:slug, :taken)
          end
        end
      end
    end
  end
end
