# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferPositions < Decidim::Query
          def self.for(offer)
            new(offer).query
          end

          def initialize(offer)
            @offer = offer
          end

          def query
            Decidim::Volunteering::Position.where(decidim_volunteering_offer_id: @offer.id)
                                           .joins(<<~SQL)
                                             LEFT JOIN decidim_volunteering_offer_application_positions dvoap
                                               ON dvoap.decidim_volunteering_offer_position_id = decidim_volunteering_offer_positions.id
                                             LEFT JOIN decidim_volunteering_offer_applications dvoa
                                               ON dvoa.id = dvoap.decidim_volunteering_offer_application_id AND dvoa.application_status IN ('awaiting', 'in_recruitment', 'accepted')
                                           SQL
                                           .group("decidim_volunteering_offer_positions.id", "decidim_volunteering_offer_positions.title")
                                           .order(:title)
                                           .where("decidim_volunteering_offer_positions.decidim_volunteering_offer_id = ?", @offer.id)
                                           .select(<<~SQL.squish)
                                             decidim_volunteering_offer_positions.id,
                                             decidim_volunteering_offer_positions.title,
                                             decidim_volunteering_offer_positions.description,
                                             decidim_volunteering_offer_positions.decidim_volunteering_offer_id,
                                             COUNT(dvoa.id) AS quantity
                                           SQL
          end
        end
      end
    end
  end
end
