# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class OrganizationFooterMenu < Decidim::Query
        def initialize(organization)
          @organization = organization
        end

        def query
          Decidim::Cms::Navigations::Menu.find_by(organization: @organization, show_in_footer: true)
        end
      end
    end
  end
end
