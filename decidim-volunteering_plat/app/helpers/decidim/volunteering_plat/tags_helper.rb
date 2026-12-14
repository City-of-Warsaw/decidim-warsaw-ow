# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module TagsHelper

      def switch_radio_tag(name, options, html_options = {})
        switch_classes = ["ow-switch"]
        switch_classes.concat(html_options[:class].split) if html_options[:class].present?

        content_tag(:div, { class: switch_classes.join(" ") }.update(html_options.stringify_keys)) do
          options.map do |option|
            content_tag(:label) do
              radio_button_tag(name, option[:value], option[:checked], class: "sr-only") +
                content_tag(:span, option[:label], class: "ow-switch__option")
            end
          end.join.html_safe
        end
      end

      def optional_field_indicator
        content_tag(:span, "(#{t("optionally")})", class: "font-normal lowercase form-label-optional-text")
      end

      def required_indicator
        visible_title = content_tag(:span, "*", "aria-hidden": true, class: "text-error-600")
        screenreader_title = content_tag(
          :span,
          I18n.t("required", scope: "forms"),
          class: "sr-only"
        )
        content_tag(
          :span,
          visible_title + screenreader_title,
          title: I18n.t("required", scope: "forms"),
          data: { controller: "tooltip", tooltip: true, disable_hover: false, keep_on_hover: true },
          class: "label-required"
        ).html_safe
      end
    end
  end
end
