# frozen_string_literal: true

module Decidim
  module Volunteering
    class ActivePartnerOrganizations < Decidim::Query

      def initialize(organization)
        @organization = organization
      end

      def query
        Decidim::Volunteering::PartnerOrganization.where(organization: @organization, deleted_at: nil)
                                                  .order(name: :asc)
      end
    end
  end
end
