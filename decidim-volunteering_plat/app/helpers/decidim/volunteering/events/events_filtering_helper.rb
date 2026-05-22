# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module EventsFilteringHelper

        FORMAT_TYPES = { online: "online", in_person: "in_person" }.freeze

        def age_filter_visible?
          action_name == "volunteer"
        end

        def age_filter_options
          Decidim::Volunteering::Event.volunteer_ages.map do |key|
            [key.first.to_s, t(key.first, scope: "decidim.volunteering.age")]
          end
        end

        def age_filter_key_from_age(age)
          Decidim::Volunteering::Event.volunteer_ages.key(age)
        end

        def age_from_filter_key(age_filter_key)
          Decidim::Volunteering::Event.volunteer_ages[age_filter_key]
        end

        def category_filter_values
          categories = Decidim::Volunteering::Event::CATEGORIES.map do |key, value|
            [value.to_s, t(key, scope: "decidim.volunteering.events.categories")]
          end
          categories.sort_by { |row| ActiveSupport::Inflector.transliterate(row.last).downcase }
        end

        def event_form_type_options
          format_types = FORMAT_TYPES.map do |key, value|
            [value, t(key, scope: "decidim.volunteering.events.format_type")]
          end

          format_types.sort_by { |row| ActiveSupport::Inflector.transliterate(row.last).downcase }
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

        def get_format_type_counters(counters)
          build_counter_hash(event_form_type_options, counters)
        end

        def age_checked?(age)
          true if age.blank? && !filter_params[:age].present?
          filter_params[:age] == age.to_s
        end

        def age_disabled?(input, counters)
          return false if input.value.blank?

          counters[input.value].zero?
        end

        def category_checked?(category)
          filter_params[:category]&.member?(category.to_s)
        end

        def form_checked?(form)
          filter_params[:form]&.member?(form.to_s)
        end

        def parse_date(date)
          return "" if date.blank? || !is_valid_date?(date)
          Date.parse(date)
        end

        def is_valid_date?(date)
          begin
            Date.parse(date).is_a?(Date)
          rescue
            false
          end
        end

        private

        def build_counter_hash(filter_facets, counters)
          filter_facets.to_h { |row| [row.first.to_s, counters[row.first.to_s].presence || 0] }
        end
      end
    end
  end
end
