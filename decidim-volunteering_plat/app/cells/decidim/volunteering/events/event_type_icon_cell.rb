# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class EventTypeIconCell < Decidim::ViewModel

        def render
          image_tag asset_pack_path("media/images/event-category-#{model.main_category}.svg"),
                    alt: "",
                    class: icon_class_names
        end

        def icon_class_names
          classes = "event-type-icon inline-block w-full h-full"
          classes += " #{options[:class]}" if options[:class].present?
          classes
        end
      end
    end
  end
end
