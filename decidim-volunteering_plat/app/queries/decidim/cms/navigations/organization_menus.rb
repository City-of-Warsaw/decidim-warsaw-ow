# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class OrganizationMenus < Decidim::Query
        def initialize(organization)
          @organization = organization
        end

        def query
          Decidim::Cms::Navigations::Menu.where(organization: @organization).order(id: :asc)
        end
      end
    end
  end
end
