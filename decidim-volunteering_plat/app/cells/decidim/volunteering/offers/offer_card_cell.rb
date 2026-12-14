# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferCardCell < Decidim::ViewModel

        include Decidim::VolunteeringPlat::DateHelper
        include Decidim::Volunteering::Offers::OffersPathHelper

        alias offer model

        def show
          render
        end

        def card_css_classes
          options[:card_classes]
        end

        def title_tag
          content_tag(options[:title_tag] || "h3", decidim_html_escape(translated_attribute(offer.title)), id: "offer-#{offer.id}-title", class: "offer-card__title")
        end

        def categories
          filter_categories = params.dig(:filter, :category)&.compact_blank || []

          offer_categories = model.categories.to_a.sort_by do |category|
            [filter_categories.include?(translated_attribute(category.title)) ? 0 : 1, translated_attribute(category.title)]
          end

          return offer_categories.first(2) if has_district?

          offer_categories.first(3)
        end

        def category_path(category)
          offer_category_path(translated_attribute(category.title), offer)
        end

        def ends_at
          offer.visibility_end_date
        end

        def remaining_expired?
          remaining_time_expired?(ends_at)
        end

        def remaining_text
          offer_card_remaining_time_text(ends_at)
        end

        def remaining_counter
          offer_card_remaining_time_counter(ends_at)
        end

        def countdown_i18n_json
          ERB::Util.json_escape(remaining_time_countdown_i18n(mode: :card).to_json)
        end

        def has_district?
          districts = model.districts.compact_blank
          model.address_district.present? || (districts.any? && districts.size == 1)
        end

        def district
          return model.address_district if model.address_district.present?

          model.districts.compact_blank.first
        end

        def offer_type_icon
          return "user" if offer.individual_offer?

          "people-group"
        end

        def offer_type
          return "individuals" if offer.individual_offer?

          "groups" if offer.group_offer?
        end
      end
    end
  end
end
