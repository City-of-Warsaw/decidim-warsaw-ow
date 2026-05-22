# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        module Templates
          module Filterable
            extend ActiveSupport::Concern

            included do
              include Decidim::Volunteering::Admin::Filterable
              helper Decidim::Volunteering::DocumentGenerator::Admin::FilterTemplatesHelper

              def filters
                [:status, :template_type]
              end

              def search_field_predicate
                :volunteer_name
              end
            end
          end
        end
      end
    end
  end
end
