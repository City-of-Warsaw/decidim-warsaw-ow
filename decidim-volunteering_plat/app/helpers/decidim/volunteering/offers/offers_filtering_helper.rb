# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module OffersFilteringHelper

        PARTICIPATION_FORMS = {
          on_site: "on_site",
          online: "online",
          away: "away"
        }.freeze

        def category_filter_values
          @categories ||= Decidim::Volunteering::Offers::Category.where(organization: current_organization)
                                                                 .map { |category| [translated_attribute(category.title)] }
        end

        def category_checked?(category)
          filter_params[:category]&.member?(category.to_s)
        end

        def age_filter_options
          Decidim::Volunteering::Offer::VOLUNTEER_AGE.map do |key|
            [key.first.to_s, t(key.first, scope: "decidim.volunteering.age")]
          end
        end

        def age_checked?(age)
          true if age.blank? && !filter_params[:age].present?
          filter_params[:age] == age.to_s
        end

        def age_from_filter_key(age_filter_key)
          Decidim::Volunteering::Offer::VOLUNTEER_AGE[age_filter_key.to_sym]
        end

        def districts_filter_options
          values = [{ value: "all", label: I18n.t("districts.warsaw.all", scope: "decidim.volunteering.offers"), district: false, data: { checkboxes_tree: "district_all" } }]
          values.concat(districts.sort_by!(&:first).map { |item| { value: item.first, label: item.last, district: true, data: { children_checkbox: "district_all" } } })
        end

        def district_checked?(district)
          return true if filter_params[:district]&.member?(districts_filter_options.first[:value])

          filter_params[:district]&.member?(district.to_s)
        end

        def checked_districts
          return [] unless filter_params[:district].present?

          filter_params[:district] & districts.map(&:first)
        end

        def checked_categories
          return [] unless filter_params[:category].present?

          filter_params[:category] & category_filter_values.map(&:first)
        end

        def offer_format_type_values
          PARTICIPATION_FORMS.map do |key, value|
            [value, t(key, scope: "decidim.volunteering.offers.filters.participation_form_type")]
          end
        end

        def offer_type_values
          Decidim::Volunteering::Offer::OFFER_TYPES.keys.map do |key|
            [key, t(key, scope: "decidim.volunteering.offers.type_of_offers")]
          end
        end

        def format_type_checked?(format_type)
          filter_params[:format_type]&.member?(format_type.to_s)
        end

        def offer_type_checked?(offer_type)
          filter_params[:offer_type]&.member?(offer_type.to_s)
        end

        def recipients_values
          Decidim::Volunteering::Offer::RECIPIENTS.keys.excluding(:individuals).map { |key| [key, t(key, scope: "decidim.volunteering.offers.filters.recipients")] }
                                                  .sort_by { |row| ActiveSupport::Inflector.transliterate(row.last).downcase }
        end

        def recipient_checked?(recipient)
          filter_params[:recipient]&.member?(recipient.to_s)
        end

        def get_age_counters(counters)
          counters = age_filter_options.to_h { |key| [key.first, counters[age_from_filter_key(key.first)] || 0] }

          counters = counters.map.with_index do |row, index|
            [row.first, counters.values[0..index].sum]
          end

          build_counter_hash(age_filter_options, counters.to_h)
        end

        def get_category_counters(counters)
          build_counter_hash(category_filter_values, counters)
        end

        def get_district_counters(counters)
          build_counter_hash(districts, counters)
        end

        def get_format_type_counters(counters)
          build_counter_hash(offer_format_type_values, counters)
        end

        def get_offer_type_counters(counters)
          build_counter_hash(offer_type_values, counters)
        end

        def get_recipient_counters(counters)
          build_counter_hash(recipients_values, counters)
        end

        private

        def build_counter_hash(filter_facets, counters)
          filter_facets.to_h { |row| [row.first.to_s, counters[row.first.to_s].presence || 0] }
        end

        def districts
          Decidim::VolunteeringPlat::Districts.districts
        end
      end
    end
  end
end
