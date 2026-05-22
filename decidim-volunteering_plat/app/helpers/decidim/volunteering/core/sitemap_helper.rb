# frozen_string_literal: true

module Decidim
  module Volunteering
    module Core
      module SitemapHelper

        def sitemap_content
          build_sitemap_content(Rails.application.config.visual_sitemap_configuration)
        end

        private

        def build_sitemap_content(items, level = 0)
          return "".html_safe if items.blank?

          list_class_names = []
          list_class_names << "ml-6" if level > 0

          content_tag(:ul, class: list_class_names.join(" ")) do
            safe_join(items.map do |item|
              text = item[:label].respond_to?(:call) ? eval_in_view(item[:label]) : item[:label]
              url = item[:url].present? ? eval_in_view(item[:url]) : nil
              link_or_label = url.present? ? content_tag(:a, text, href: url, class: "ow-link") : content_tag(:span, text, class: "font-bold")
              children = item[:items].present? ? build_sitemap_content(item[:items], level + 1) : "".html_safe
              content_tag(:li, class: "my-4") { (link_or_label + children).html_safe }
            end)
          end
        end

        def eval_in_view(value)
          return value unless value.respond_to?(:call)

          instance_exec(&value)
        end
      end
    end
  end
end
