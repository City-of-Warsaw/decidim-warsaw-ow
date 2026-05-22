# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OrganizationActiveOffers < Decidim::Query

        attr_reader :organization

        def initialize(organization)
          @organization = organization
        end

        def query
          Decidim::Volunteering::Offer.where(organization:)
                                      .where("visibility_start_date <= :current_date AND visibility_end_date >= :current_date", current_date: Time.zone.today)
                                      .status_active
        end
      end
    end
  end
end
