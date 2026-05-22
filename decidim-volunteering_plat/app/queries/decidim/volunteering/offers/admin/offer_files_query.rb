module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferFilesQuery < Decidim::Query
          def initialize(offer, filters = {}, catalog_id = nil)
            @offer = offer
            @filters = filters || {}
            @catalog_id = catalog_id
          end

          def query
            files_query = Decidim::Volunteering::Offers::OfferFile.where(decidim_volunteering_offer_id: @offer.id)
            files_query = files_query.where(decidim_volunteering_catalog_id: @catalog_id) if @catalog_id.present?
            filter_by_name(files_query)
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
