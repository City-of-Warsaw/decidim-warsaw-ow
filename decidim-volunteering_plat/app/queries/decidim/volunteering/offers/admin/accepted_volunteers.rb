module Decidim
  module Volunteering
    module Offers
      module Admin
        class AcceptedVolunteers < Decidim::Query
          def initialize(offer, filters = {})
            @offer = offer
            @filters = filters || {}
          end

          def query
            query = Decidim::Volunteering::Offers::OfferApplication.where(decidim_volunteering_offer_id: @offer.id, application_status: "accepted").order(:id)
            query = filter_by_offer_position(query)
            filter_by_tags(query)
          end

          def filter_by_offer_position(query)
            if @filters[:offer_position].present?
              query = query.joins(:offer_application_positions)
                          .where(decidim_volunteering_offer_application_positions: { decidim_volunteering_offer_position_id: Array(@filters[:offer_position]) })
                          .distinct
            end
            query
          end

          def filter_by_tags(query)
            if @filters[:offer_tags].present?
              query = query
                      .joins(:offer_application_tags)
                      .where(offer_application_tags: { decidim_volunteering_offer_tag_id: @filters[:offer_tags] })
                      .distinct
            end
            query
          end
        end
      end
    end
  end
end
