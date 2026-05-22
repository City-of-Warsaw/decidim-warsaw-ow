# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module MetaTagsHelper
      extend ActiveSupport::Concern

      included do

        def add_decidim_meta_image_url(image_url)
          @decidim_meta_image_url ||= image_url || asset_pack_url("media/images/og_image.png")
        end
      end
    end
  end
end
