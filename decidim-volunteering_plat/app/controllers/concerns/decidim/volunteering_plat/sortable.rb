# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module Sortable
      extend ActiveSupport::Concern

      included do

        helper Decidim::VolunteeringPlat::SortableHelper

        helper_method :sort_options, :query_params_with, :sort_name, :sort_dir, :default_sort_option

        def query_params_with(hash)
          params.to_unsafe_h.deep_symbolize_keys.merge(hash)
        end

        def sort_name
          helpers.sort_name_param_value&.to_sym
        end

        def sort_dir
          helpers.sort_dir_param_value&.to_sym
        end
      end
    end
  end
end
