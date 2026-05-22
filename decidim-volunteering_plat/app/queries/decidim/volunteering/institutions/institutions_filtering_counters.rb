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
            .select("unnest(array_append(districts, address_district)) AS key, COUNT(*) AS count")
            .group("key")
            .map { |row| [row.key, row.count] }.to_h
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
