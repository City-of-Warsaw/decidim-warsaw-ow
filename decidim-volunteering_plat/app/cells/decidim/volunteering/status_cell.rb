# frozen_string_literal: true

module Decidim
  module Volunteering
    class StatusCell < Decidim::ViewModel

      def render
        content_tag(:div, class: classes) do
          elements = []
          elements << ow_icon(icon_name, class: "badge__icon") if icon_name.present?
          elements << content_tag(:span, content, class: "badge__text")
          safe_join(elements)
        end
      end

      protected

      def content
        raise NotImplementedError, "#{self.class.name} must implement #content"
      end

      def classes
        ["badge", color].compact.join(" ")
      end

      def color
        return "badge--warning" if warning?

        return "badge--success" if success?

        return "badge--error" if error?

        "badge--neutral" if neutral?
      end

      def icon_name
        nil
      end

      def success?
        false
      end

      def warning?
        false
      end

      def error?
        false
      end

      def neutral?
        false
      end
    end
  end
end
