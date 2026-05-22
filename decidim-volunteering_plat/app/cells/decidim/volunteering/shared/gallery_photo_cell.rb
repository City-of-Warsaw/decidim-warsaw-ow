# frozen_string_literal: true

module Decidim
  module Volunteering
    module Shared
      class GalleryPhotoCell < Decidim::ViewModel
        def show
          render
        end

        private

        def index
          @options[:index]
        end

        def image_alt
          strip_tags(description).presence || strip_tags(translated_attribute(model.title)).presence || t("alt", scope: "decidim.application.photo")
        end

        def image_thumb
          image_tag model.thumbnail_url, alt: image_alt
        end

        def image_big
          image_tag model.big_url, alt: image_alt
        end

        def title
          decidim_escape_translated(model.title)
        end

        def short_description
          decidim_sanitize_editor html_truncate(description, length: 100, separator: "...")
        end

        def description
          translated_attribute(model.description)
        end
      end
    end
  end
end
