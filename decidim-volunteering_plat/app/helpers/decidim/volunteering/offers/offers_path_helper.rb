# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module OffersPathHelper

        def offer_category_path(category, offer)
          offers_path_with_filter_param(:category, [category], offer)
        end

        def offer_district_path(district, offer)
          offers_path_with_filter_param(:district, [district], offer)
        end

        def offers_path_with_filter_param(param_name, param_value, offer)
          search_params = { filter: {} }
          search_params[:filter][param_name] = param_value

          if offer.individual_offer?
            decidim_volunteering_offers.individuals_offers_path(search_params)
          else
            decidim_volunteering_offers.groups_offers_path(search_params)
          end
        end
      end
    end
  end
end
