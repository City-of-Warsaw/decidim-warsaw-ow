# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module InstitutionsFilteringHelper

        def district_label_css_classes(index)
          "hidden" if index >= visible_district_items
        end

        def district_checked?(district)
          filter_params[:district]&.member?(district.to_s)
        end

        def districts_filter_options
          districts.sort_by!(&:first).map { |item| { value: item.first, label: item.last, district: true } }
        end

        def get_district_counters(counters)
          build_counter_hash(districts, counters)
        end

        def build_counter_hash(filter_facets, counters)
          filter_facets.to_h { |row| [row.first.to_s, counters[row.first.to_s].presence || 0] }
        end

        def districts
          Decidim::VolunteeringPlat::Districts.districts
        end

        def visible_district_items
          5
        end
      end
    end
  end
end
