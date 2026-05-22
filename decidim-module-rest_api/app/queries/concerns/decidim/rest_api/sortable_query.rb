# frozen_string_literal: true

module Decidim
  module RestApi
    module SortableQuery
      extend ActiveSupport::Concern

      included do

        def sort_query(query)
          if sort_by.present? && allowed_sort_by_options.include?(sort_by)
            return query.order(sort_by => sort_dir)
          end

          query
        end

        private

        def allowed_sort_by_options
          []
        end

        def default_sort_by
          "id"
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
