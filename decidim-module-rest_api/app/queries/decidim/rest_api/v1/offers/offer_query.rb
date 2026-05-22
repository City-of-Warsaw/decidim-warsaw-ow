# frozen_string_literal: true

module Decidim
  module RestApi
    module V1
      module Offers
        class OfferQuery < Decidim::Query

          attr_reader :id

          def initialize(id)
            @id = id
          end

          def query
            Decidim::Volunteering::Offer.where(id:)
                                        .where("visibility_start_date <= :current_date AND visibility_end_date >= :current_date", current_date: Time.zone.today)
                                        .status_active
                                        .first!
          end

          def self.for(id)
            new(id).query
          end
        end
      end
    end
  end
end
