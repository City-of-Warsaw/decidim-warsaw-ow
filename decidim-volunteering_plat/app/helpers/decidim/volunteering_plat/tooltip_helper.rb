# frozen_string_literal: true

module Decidim
  # This helper includes some methods to help with the inclusion of tooltips
  # on the layout.
  module VolunteeringPlat
    module TooltipHelper
      extend ActiveSupport::Concern
      included do
        def with_tooltip(title, opts = {}, &)
          content_tag(:span, title:,
                      class: opts.dig(:wrapper, :class),
                      tabindex: opts[:tabindex] || "0",
                      data: { controller: "tooltip", tooltip_tooltip_value: content_tag(:div, title, id: opts[:id], class: opts[:class] || "bottom", role: "tooltip", "aria-hidden": "true"), tooltip_disabled: opts[:disabled] }) do
            capture(&).html_safe
          end
        end
      end
    end
  end
end
