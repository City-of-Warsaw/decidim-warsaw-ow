# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module SurveysFilterable
          extend ActiveSupport::Concern
          included do
            include Decidim::Admin::Filterable

            def base_query
              collection
            end
          end
        end
      end
    end
  end
end
