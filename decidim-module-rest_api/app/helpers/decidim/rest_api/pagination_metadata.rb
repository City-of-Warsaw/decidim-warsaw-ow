# frozen_string_literal: true

module Decidim
  module RestApi
    module PaginationMetadata

      def get_pagination_metadata(collection)
        {
          page: collection.current_page,
          page_size: collection.limit_value,
          next_page: collection.next_page,
          prev_page: collection.prev_page,
          total_pages: collection.total_pages,
          total_count: collection.total_count
        }
      end
    end
  end
end
