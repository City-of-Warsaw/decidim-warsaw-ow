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

        # Position 1 is the first homepage card. The remaining slots are filled
        # with the newest visible articles, excluding that highlight.
        def homepage(limit: 3)
          highlight = query.find_by(highlight_position: 1)
          rest = query.where.not(id: highlight&.id).limit(highlight ? limit - 1 : limit)

          [highlight, *rest].compact
        end

        def highlighted
          query.where.not(highlight_position: nil).reorder(:highlight_position)
        end
      end
    end
  end
end
