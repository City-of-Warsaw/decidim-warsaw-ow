# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OrganizationActiveOffers < Decidim::Query

        attr_reader :organization

        # date - the day the offers have to be visible on. Defaults to the current day.
        def initialize(organization, date = Time.zone.today)
          @organization = organization
          @date = date
        end

        def query
          Decidim::Volunteering::Offer.where(organization:)
                                      .where("visibility_start_date <= :current_date AND visibility_end_date >= :current_date", current_date: @date)
                                      .status_active
        end
      end
    end
  end
end
