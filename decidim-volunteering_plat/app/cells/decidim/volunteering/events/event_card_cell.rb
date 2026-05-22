module Decidim
  module Volunteering
    module Events
      class EventCardCell < Decidim::ViewModel
        include Decidim::Core::Engine.routes.url_helpers
        include EventHelper

        helper EventHelper
        helper Decidim::Volunteering::Events::ApplicationHelper

        alias event model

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
          main_category = { label: t(event.main_category, scope: "decidim.volunteering.events.categories"), name: event.main_category }
          additional_categories = event.categories
                                       .map { |category| { name: category, label: t("categories.#{category}", scope: "decidim.volunteering.events") } }
                                       .sort_by { |category| ActiveSupport::Inflector.transliterate(category[:label]).downcase }
                                       .slice(0, 2)
          [main_category, *additional_categories]
        end

        def event_path(model)
          decidim_volunteering_events.event_path(model)
        end
      end
    end
  end
end
