# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module Paginable
      extend ActiveSupport::Concern

      included do
        helper_method :per_page, :page_offset
        helper Decidim::VolunteeringPlat::PaginationHelper

        def paginate(resources)
          resources.page(params[:page]).per(per_page)
        end

        def per_page
          params[:per_page].presence&.to_i || 18
        end

        def page_offset
          [params[:page].to_i - 1, 0].max * per_page
        end
      end
    end
  end
end
