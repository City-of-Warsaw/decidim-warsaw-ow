# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module IndividualApplicationsFilterable
          extend ActiveSupport::Concern

          include Decidim::Admin::Filterable

          included do
            def base_query
              collection
            end
          end
        end
      end
    end
  end
end
