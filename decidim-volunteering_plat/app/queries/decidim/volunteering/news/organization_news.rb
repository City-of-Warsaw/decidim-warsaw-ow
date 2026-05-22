# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      class OrganizationNews < Decidim::Query

        def initialize(organization)
          @organization = organization
        end

        def self.for(organization)
          new(organization).query
        end

        def query
          Decidim::Volunteering::News::News.where.not(published_at: nil)
                                           .where('(visibility_start_date IS NULL OR visibility_start_date <= :date) AND (visibility_end_date IS NULL OR visibility_end_date >= :date)',
                                                  date: Time.current)
                                           .sort_by_publish_date(:desc)
                                           .active
        end
      end
    end
  end
end
