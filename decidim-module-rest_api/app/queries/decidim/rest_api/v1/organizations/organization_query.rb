# frozen_string_literal: true

module Decidim
  module RestApi
    module V1
      module Organizations
        class OrganizationQuery < Decidim::Query

          attr_reader :id, :organization

          def initialize(id, organization)
            @id = id
            @organization = organization
          end

          def call
            base_query = Decidim::Volunteering::Institutions::Institution.where(organization:)
            base_query = base_query.where(id:, status: [Volunteering::Institutions::Enums::InstitutionStatus::CONFIRMED,
                                                        Volunteering::Institutions::Enums::InstitutionStatus::REQUIRES_CYCLIC_VALIDATION])
                                   .or(base_query.where("decidim_volunteering_institutions.status IN (?) AND decidim_volunteering_institutions.verified_at IS NOT NULL",
                                                        [Volunteering::Institutions::Enums::InstitutionStatus::REJECTED, Volunteering::Institutions::Enums::InstitutionStatus::REQUIRES_VALIDATION]))
            base_query.first!
          end

          def self.for(id, organization)
            new(id, organization).call
          end
        end
      end
    end
  end
end
