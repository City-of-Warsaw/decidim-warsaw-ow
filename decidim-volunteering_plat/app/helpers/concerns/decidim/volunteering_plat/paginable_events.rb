# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module PaginableEvents
      extend ActiveSupport::Concern
      include Paginable

      included do
        def per_page = 5
      end
    end
  end
end
