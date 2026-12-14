# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      # Organizers with at least one active offer. Shared by the home page tile and the statistics API,
      # so both always report the same number.
      class OrganizersWithActiveOffers < Decidim::Query
        def initialize(organization)
          @organization = organization
        end

        def query
          Institution
            .joins(:offers)
            .where(organization: @organization)
            .where.not(status: [Enums::InstitutionStatus::NEW, Enums::InstitutionStatus::DELETED])
            .where(offers: { status: :active })
            .distinct
        end
      end
    end
  end
end
