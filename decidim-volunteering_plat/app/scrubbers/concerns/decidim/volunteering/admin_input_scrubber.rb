# frozen_string_literal: true

module Decidim
  module Volunteering
    module AdminInputScrubber
      extend ActiveSupport::Concern
      included do

        private

        DECIDIM_ALLOWED_TAGS = %w(img video audio source comment iframe).freeze

        def custom_allowed_attributes
          super + %w(frameborder allowfullscreen controls) - %w(onerror)
        end

        def custom_allowed_tags
          super + DECIDIM_ALLOWED_TAGS + %w(figure figcaption)
        end
      end
    end
  end
end
