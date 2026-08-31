# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      class InstitutionsFilteringCounters < Decidim::Query

        attr_reader :organization

        def self.for(organization)
          new(organization).query
        end

        def initialize(organization)
          @organization = organization
        end

        def query
          {
            district: district_counters
          }
        end

        private

        def district_counters
          active_institutions
            .joins(<<~SQL.squish)
              CROSS JOIN LATERAL unnest(array_remove(array_append(districts, address_district), NULL)) AS offer_districts(key)
            SQL
            .group("offer_districts.key")
            .pluck(
              "offer_districts.key",
              Arel.sql("COUNT(DISTINCT decidim_volunteering_institutions.id)")
            ).to_h
        end

        def active_institutions
          Decidim::Volunteering::Institutions::Institution
            .where(organization:)
            .where.not(status: [:new, :deleted])
            .joins(:offers)
            .where(offers: { status: :active })
        end
      end
    end
  end
end
