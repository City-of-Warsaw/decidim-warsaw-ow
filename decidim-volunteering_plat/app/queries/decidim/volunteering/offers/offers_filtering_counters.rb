# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OffersFilteringCounters < Decidim::Query
        include Decidim::SqlSanitizer

        def initialize(query)
          @query = query
        end

        def query
          {
            age: age_counters,
            category: category_counters,
            district: district_counters,
            format_type: format_type_counters,
            offer_type: offer_type_counters,
            recipient: recipient_counters
          }
        end

        def age_counters
          query = @query.filter_by_offer_type(base_query)
          query = @query.filter_by_category(query, false)
          query = @query.filter_by_recipient(query)
          query = @query.filter_by_district(query)
          query = @query.filter_by_format_type(query)
          query.select("volunteer_age, COUNT(DISTINCT(decidim_volunteering_offers.id)) AS count")
               .group("volunteer_age")
               .order("volunteer_age ASC NULLS FIRST")
               .map { |row| [row.volunteer_age, row.count] }.to_h
        end

        def category_counters
          query = @query.filter_by_offer_type(base_query)
          query = @query.filter_by_age(query)
          query = @query.filter_by_recipient(query)
          query = @query.filter_by_district(query)
          query = @query.filter_by_format_type(query)
          locale = safe_locale
          query.joins(:categories).select("decidim_volunteering_offer_categories.title ->> '#{locale}' as key, COUNT(DISTINCT(decidim_volunteering_offers.id)) AS count")
               .group("decidim_volunteering_offer_categories.title ->> '#{locale}'")
               .map { |row| [row.key, row.count] }.to_h
        end

        def district_counters
          query = @query.filter_by_offer_type(base_query)
          query = @query.filter_by_age(query)
          query = @query.filter_by_recipient(query)
          query = @query.filter_by_category(query, false)
          query = @query.filter_by_format_type(query)
          query.select("unnest(array_append(districts, address_district)) AS key, COUNT(DISTINCT(decidim_volunteering_offers.id)) AS count")
               .group("key")
               .map { |row| [row.key, row.count] }.to_h
        end

        def format_type_counters
          query = @query.filter_by_offer_type(base_query)
          query = @query.filter_by_age(query)
          query = @query.filter_by_recipient(query)
          query = @query.filter_by_district(query)
          query = @query.filter_by_category(query, false)
          query.select("COUNT(DISTINCT(decidim_volunteering_offers.id)) FILTER (
                          WHERE location_type IN ('exact_address', 'districts')
                        ) AS on_site,
                        COUNT(DISTINCT(decidim_volunteering_offers.id)) FILTER (
                          WHERE location_type IN ('online')
                        ) AS online,
                        COUNT(DISTINCT(decidim_volunteering_offers.id)) FILTER (
                          WHERE location_type IN ('away')
                        ) AS away")
                       .to_a
                       .first
        end

        def offer_type_counters
          query = @query.filter_by_age(base_query)
          query = @query.filter_by_category(query, false)
          query = @query.filter_by_recipient(query)
          query = @query.filter_by_district(query)
          query = @query.filter_by_format_type(query)
          query.select("unnest(offer_types) AS key, COUNT(DISTINCT(decidim_volunteering_offers.id)) AS count")
               .group("key")
               .map { |row| [row.key, row.count] }.to_h
        end

        def recipient_counters
          query = @query.filter_by_age(base_query)
          query = @query.filter_by_category(query, false)
          query = @query.filter_by_offer_type(query)
          query = @query.filter_by_district(query)
          query = @query.filter_by_format_type(query)
          query.select("unnest(recipients) AS key, COUNT(DISTINCT(decidim_volunteering_offers.id)) AS count")
               .group("key")
               .map { |row| [row.key, row.count] }.to_h
        end

        def base_query
          @query.filter_by_published_in_current_organization
        end
      end
    end
  end
end
