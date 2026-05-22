# frozen_string_literal: true

module Decidim
  module RestApi
    module V1
      module Organizations
        class OrganizationsQuery < Decidim::Query

          include SortableQuery

          attr_reader :organization

          def initialize(organization, options = {})
            @organization = organization
            @options = options
          end

          def query
            base_query = Decidim::Volunteering::Institutions::Institution.where(organization:)

            base_query = base_query
              .where(status: [Volunteering::Institutions::Enums::InstitutionStatus::CONFIRMED,
                              Volunteering::Institutions::Enums::InstitutionStatus::REQUIRES_CYCLIC_VALIDATION])
              .or(base_query.where("decidim_volunteering_institutions.status IN (?) AND decidim_volunteering_institutions.verified_at IS NOT NULL", [Volunteering::Institutions::Enums::InstitutionStatus::REJECTED, Volunteering::Institutions::Enums::InstitutionStatus::REQUIRES_VALIDATION]))
            base_query = filter_by_name(base_query) if @options[:query].present?
            sort_query(base_query)
          end

          def self.for(organization, options)
            new(organization, options).query
          end

          private

          def allowed_sort_by_options
            %w(created_at name)
          end

          def default_sort_by
            "name"
          end

          def default_sort_dir
            "asc"
          end

          def filter_by_name(query)
            query.where("decidim_volunteering_institutions.name ILIKE :name OR decidim_volunteering_institutions.short_name ILIKE :name", name: "%#{@options[:query]}%")
          end
        end
      end
    end
  end
end
