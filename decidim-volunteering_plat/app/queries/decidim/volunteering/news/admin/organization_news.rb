# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module Admin
        class OrganizationNews < Decidim::Query

          def initialize(organization)
            @organization = organization
          end

          def query
            Decidim::Volunteering::News::News.where(organization: @organization)
          end
        end
      end
    end
  end
end
