module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferCatalogsQuery < Decidim::Query
          def initialize(offer, filters = {})
            @offer = offer
            @filters = filters || {}
          end

          def query
            catalogs_query = Decidim::Volunteering::Offers::OfferCatalog.where(decidim_volunteering_offer_id: @offer.id)
            filter_by_name(catalogs_query)
          end

          def filter_by_name(query)
            return query if @filters[:search].blank?

            sanitized_term = ActiveRecord::Base.sanitize_sql_like(@filters[:search])
            query.where("name ILIKE ?", "%#{sanitized_term}%")
          end
        end
      end
    end
  end
end