# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class EventsFilteringCounters < Decidim::Query

        def initialize(query)
          @query = query
        end

        def query
          {
            category: category_counters,
            age: age_counters,
            format_type: format_type_counters
          }
        end

        def category_counters
          query = @query.filter_by_format(base_query)
          query = @query.filter_by_dates(query)
          query = @query.filter_by_age(query)
          query.select("unnest(array_append(categories, main_category)) AS key, COUNT(*) AS count")
               .group("key")
               .map { |row| [row.key, row.count] }.to_h
        end

        def age_counters
          query = @query.filter_by_category(base_query)
          query = @query.filter_by_format(query)
          query = @query.filter_by_dates(query)
          query.select("age, COUNT(*) AS count")
               .group("age")
               .order("age ASC NULLS FIRST")
               .map { |row| [row.age, row.count] }.to_h
        end

        def format_type_counters
          query = @query.filter_by_category(base_query)
          query = @query.filter_by_dates(query)
          query = @query.filter_by_age(query)
          query.select("COUNT(*) FILTER (
                          WHERE online = true
                        ) AS online_count,
                        COUNT(*) FILTER (
                          WHERE in_person = true
                        ) AS in_person_count")
               .map do |row|
            [:online_count, :in_person_count].map { |field| [field.to_s.gsub("_count", ""), row[field]] }
          end.first.to_h
        end

        def base_query
          query = @query.filter_by_published_in_current_organization
          @query.filter_by_recipient(query)
        end
      end
    end
  end
end
