# frozen_string_literal: true

module Decidim
  class MetaImageUploader < Decidim::RecordImageUploader
    set_variants do
      { default: { resize_to_fit: [1200, 630] } }
    end
  end
end
