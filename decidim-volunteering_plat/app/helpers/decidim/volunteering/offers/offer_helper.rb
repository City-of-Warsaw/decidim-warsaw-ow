# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module OfferHelper

        def schema_json
          Decidim::Volunteering::Offers::OfferSchemaOrgService.new(@offer).build
        end
      end
    end
  end
end
