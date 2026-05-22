# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OrganizationExpiringOffers < Decidim::Query

        attr_reader :organization

        def initialize(organization, limit = 4)
          @organization = organization
          @limit = limit
        end

        def query
          Decidim::Volunteering::Offer.where(organization:)
                                      .where("visibility_end_date >= :current_date", current_date: Time.zone.today)
                                      .order(:visibility_end_date => :asc)
                                      .limit(@limit)
                                      .status_active
        end
      end
    end
  end
end
