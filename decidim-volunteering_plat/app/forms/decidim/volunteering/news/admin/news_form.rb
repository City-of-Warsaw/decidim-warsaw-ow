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
          attribute :highlight_position, Integer

          validates :title, :body, :lead, translatable_presence: true
          validates :slug, presence: true, length: { maximum: 400 }, format: { with: Decidim::Volunteering::News::News.slug_format }
          validates :featured_image, passthru: { to: Decidim::Volunteering::News::News }
          validates :highlight_position, inclusion: { in: Decidim::Volunteering::News::News::HIGHLIGHT_POSITIONS }, allow_nil: true

          validate :unique_slug
          validate :validate_dates
          validate :featured_image
          validate :highlight_position_not_taken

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
                            .where.not(id: current_news_id)
                            .any?

            errors.add(:slug, :taken)
          end

          def highlight_position=(value)
            return super(nil) if value.blank?

            super(Integer(value, exception: false))
          end

          def highlight_position_options
            [none_highlight_option] + Decidim::Volunteering::News::News::HIGHLIGHT_POSITIONS.map do |position|
              [highlight_position_label(position), position]
            end
          end

          def taken_highlight_positions
            highlight_holders.keys
          end

          private

          def highlight_position_not_taken
            return if highlight_position.blank?
            return unless highlight_holders.key?(highlight_position)

            errors.add(:highlight_position, :taken)
          end

          def none_highlight_option
            [I18n.t("highlight_position.none", scope: i18n_form_scope), ""]
          end

          def highlight_position_label(position)
            label = I18n.t("highlight_position.position_#{position}", scope: i18n_form_scope)
            holder = highlight_holders[position]
            return label if holder.blank?

            key = holder.published? ? "highlight_position.occupied" : "highlight_position.occupied_unpublished"
            I18n.t(key, scope: i18n_form_scope, label:)
          end

          def highlight_holders
            return {} if current_organization.blank?

            @highlight_holders ||= begin
              relation = Decidim::Volunteering::News::News
                         .where(decidim_organization_id: current_organization.id)
                         .where.not(highlight_position: nil)
              relation = relation.where.not(id: current_news_id) if current_news_id.present?
              relation.index_by(&:highlight_position)
            end
          end

          def current_news_id
            id.presence || context.try(:news_id)
          end

          def i18n_form_scope
            "decidim.volunteering.news.admin.news.form"
          end
        end
      end
    end
  end
end
