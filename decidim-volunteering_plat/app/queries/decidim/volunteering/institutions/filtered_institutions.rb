# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      class FilteredInstitutions < Decidim::Query

        attr_reader :organization

        def self.for(organization, filters = {})
          new(organization, filters).query
        end

        def initialize(organization, filters)
          @organization = organization
          @filters = filters
        end

        def query

          base_query = Decidim::Volunteering::Institutions::Institution.where(organization:)

          active_institutions = base_query
                                  .where.not(status: [Enums::InstitutionStatus::NEW,
                                                      Enums::InstitutionStatus::DELETED,
                                                      Enums::InstitutionStatus::DRAFT,
                                                      Enums::InstitutionStatus::REJECTED,
                                                      Enums::InstitutionStatus::REQUIRES_VALIDATION])
                                  .or(base_query.where("decidim_volunteering_institutions.status IN (?) AND decidim_volunteering_institutions.verified_at IS NOT NULL", [Enums::InstitutionStatus::REJECTED, Enums::InstitutionStatus::REQUIRES_VALIDATION]))
                                  .order("name ASC")

          unless ActiveModel::Type::Boolean.new.cast(@filters[:without_offers])
            active_institutions = active_institutions
                                    .joins(:offers)
                                    .where(offers: { status: :active })
          end

          if @filters[:district].present?
            active_institutions = active_institutions
                                    .joins(:offers)
                                    .where(offers: { status: :active })
                                    .where(
                                      "address_district IN (:districts) OR districts && ARRAY[:districts]::varchar[]",
                                      districts: @filters[:district].compact_blank
                                    )
          end

          active_institutions.distinct
        end
      end
    end
  end
end
