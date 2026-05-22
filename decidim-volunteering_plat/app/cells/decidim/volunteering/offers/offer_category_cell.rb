# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferCategoryCell < Decidim::ViewModel

        alias category model

        def category_link
          return decidim_volunteering_offers.individuals_offers_path(url_params) if individual_type?

          decidim_volunteering_offers.groups_offers_path(url_params)
        end

        def category_icon(category)
          return if category.category_name.blank?

          name = category.category_name.gsub("_", "-")
          image_pack_tag("media/images/offer-category-#{name}.svg", alt: "", role: "presentation", loading: "lazy")
        end

        def category_color
          return "bg-primary-50 hover:bg-primary-50 text-primary-800 hover:text-primary-800" if individual_type?

          "bg-tertiary-200 hover:bg-tertiary-200 text-primary-800 hover:text-primary-800"
        end

        private

        def individual_type?
          options[:type].to_sym == :individual
        end

        def url_params
          { filter: { category: [translated_attribute(category.title)] } }
        end
      end
    end
  end
end
