# frozen_string_literal: true

module Decidim
  module Volunteering
    module Admin
      module FilterableHelper
        def applied_filter?
          ransack_params.slice(*filters, search_field_predicate).any? do |_, value|
            if value.is_a?(Array)
              value.compact_blank.present?
            else
              value.present?
            end
          end
        end
      end
    end
  end
end
