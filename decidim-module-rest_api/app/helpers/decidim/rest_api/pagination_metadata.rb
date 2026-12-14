# frozen_string_literal: true

module Decidim
  module RestApi
    module PaginationMetadata

      def get_pagination_metadata(collection)
        {
          strona: collection.current_page,
          rozmiar_strony: collection.limit_value,
          nastepna_strona: collection.next_page,
          poprzednia_strona: collection.prev_page,
          liczba_stron: collection.total_pages,
          liczba_wynikow: collection.total_count
        }
      end
    end
  end
end
