# frozen_string_literal: true

module Decidim
  module Cms
    module KnowledgeBase
        class OrganizationKnowledgeItems < Decidim::Query

          def initialize(organization)
            @organization = organization
          end

          def query
            Decidim::Cms::Navigations::KnowledgeItem.where(organization: @organization)
          end
        end
    end
  end
end
