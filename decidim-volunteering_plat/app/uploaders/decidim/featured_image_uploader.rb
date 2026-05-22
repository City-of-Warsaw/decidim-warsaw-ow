# frozen_string_literal: true

module Decidim
  class FeaturedImageUploader < Decidim::RecordImageUploader

    def self.set_variants(&block)
      super do
        variants = block.call
        variants.transform_values do |opts|
          opts.reverse_merge(format: :webp)
        end
      end
    end

    set_variants do
      {
        search_results_icon: { resize_to_fill: [92, 92] },
        thumb: { resize_to_fit: [650, 400] }
      }
    end
  end
end
