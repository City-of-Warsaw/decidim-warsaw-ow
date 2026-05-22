# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module PaginationHelper
      def decidim_paginate(collection, paginate_params = {})
        return if collection.total_pages <= 1

        content_tag :div, class: "flex flex-col-reverse md:flex-row items-center gap-1 pt-12 md:pt-16 justify-center", data: { pagination: "" } do
          template = ""
          template += paginate collection, window: 2, outer_window: 1, theme: "decidim", params: paginate_params
          template.html_safe
        end
      end
    end
  end
end
