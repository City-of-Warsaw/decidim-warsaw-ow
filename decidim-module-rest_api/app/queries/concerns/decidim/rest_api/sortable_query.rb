# frozen_string_literal: true

module Decidim
  module RestApi
    module SortableQuery
      extend ActiveSupport::Concern

      included do

        def sort_query(query)
          column = allowed_sort_by_options.include?(sort_by) ? sort_by : default_sort_by
          table = query.arel_table
          # Translated titles are sorted by the requested locale, not by the whole jsonb value
          order = if column == "title"
                    Arel::Nodes::InfixOperation.new("->>", table[:title], Arel::Nodes.build_quoted(safe_locale(@options&.dig(:locale))))
                  else
                    table[column]
                  end

          # Sorting by id as a tie-breaker keeps the order stable across pages
          query.order(order.public_send(sort_dir), table[:id].public_send(sort_dir))
        end

        private

        def allowed_sort_by_options
          []
        end

        def default_sort_by
          "created_at"
        end

        def default_sort_dir
          "desc"
        end

        def sort_by
          return default_sort_by if @options.nil?

          @options[:sort_by] || default_sort_by
        end

        def sort_dir
          return default_sort_dir if @options.nil?

          %w(asc desc).include?(@options[:sort_dir]) ? @options[:sort_dir] : default_sort_dir
        end
      end
    end
  end
end
