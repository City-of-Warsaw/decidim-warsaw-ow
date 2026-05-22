# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferCategoriesCell < Decidim::ViewModel

        alias categories model

        def hidden?
          options[:hidden] == true
        end

        def component_id
          options[:id]
        end

        def offer_type
          options[:type]
        end
      end
    end
  end
end
