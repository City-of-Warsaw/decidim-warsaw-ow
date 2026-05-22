# frozen_string_literal: true

module Decidim
  module Volunteering
    module IconHelper
      include ::ActionView::Helpers::AssetUrlHelper
      include ::Shakapacker::Helper

      def ow_icon(name, options = {})
        get_ow_icon(name, "media/images/ow-icon.symbol.svg", "ow", options)
      end

      private

      def get_ow_icon(name, icons_path, prefix, options = {})
        name = Decidim.icons.find(name)["icon"] unless options[:ignore_missing]

        default_html_properties = {
          "width" => "1em",
          "height" => "1em",
          "role" => "img",
          "aria-hidden" => "true"
        }

        html_properties = options.with_indifferent_access.transform_keys(&:dasherize).slice("width", "height", "aria-label", "role", "aria-hidden", "class", "style")
        html_properties = default_html_properties.merge(html_properties)

        href = Decidim.cors_enabled ? "" : asset_pack_path(icons_path)

        content_tag :svg, html_properties do
          content_tag :use, nil, "href" => "#{href}##{prefix}-#{name}"
        end
      end
    end
  end
end
