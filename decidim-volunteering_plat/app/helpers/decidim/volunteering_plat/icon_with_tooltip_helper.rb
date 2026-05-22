# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module IconWithTooltipHelper
      def ow_icon_with_tooltip(icon_name, title, options = {})
        with_tooltip(title, options.merge(class: "top")) do
          content_tag(:span) do
            ow_icon(icon_name, aria_label: title, role: "img")
          end
        end
      end
    end
  end
end
