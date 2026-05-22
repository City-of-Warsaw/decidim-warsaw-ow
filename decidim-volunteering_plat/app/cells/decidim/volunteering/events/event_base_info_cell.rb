# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class EventBaseInfoCell < Decidim::ViewModel

        helper EventHelper

        def event_format
          types = []
          types << :in_person if model.in_person?
          types << :online if model.online?
          types.each_with_index.map do |value, index|
            text = t(value, scope: "decidim.volunteering.events.format_type")
            index.zero? ? text : text.downcase
          end
        end

        def categories
          all_categories = { label: t(model.main_category, scope: "decidim.volunteering.events.categories"), name: model.main_category }
          additional_categories = model.categories
                                       .map { |category| { name: category, label: t("categories.#{category}", scope: "decidim.volunteering.events") } }
                                       .sort_by { |category| ActiveSupport::Inflector.transliterate(category[:label]).downcase }
          [all_categories, *additional_categories]
        end

        def formatted_street
          street = "#{model.street_name} #{model.building_no}"
          if model.apartment_no.present?
            street += "/#{model.apartment_no}"
          end
          street
        end
      end
    end
  end
end
