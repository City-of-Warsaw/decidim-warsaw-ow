# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module OffersSortable
        extend ActiveSupport::Concern
        included do
          include Decidim::VolunteeringPlat::Sortable

          def default_sort_option
            :visibility_end_date_asc
          end

          def sort_options
            [:published_at_asc, :published_at_desc, :visibility_end_date_asc, :visibility_end_date_desc, :title_asc, :title_desc]
          end

          def order(offers)
            case sort_name
            when :title
              offers.sort_by_title(sort_dir || :asc)
            when :published_at
              offers.sort_by_publish_date(sort_dir || :asc)
            else
              offers.sort_by_visibility_end_date(sort_dir || :asc)
            end
          end
        end
      end
    end
  end
end
