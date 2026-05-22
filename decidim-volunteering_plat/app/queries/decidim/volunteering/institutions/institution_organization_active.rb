# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      class InstitutionOrganizationActive < Decidim::Query

        attr_reader :organization

        def initialize(organization, filters = {}, sort = {})
          @organization = organization
          @filters = filters || {}
          @sort = sort
        end

        def query
          institutions_query = Decidim::Volunteering::Institutions::Institution.where("decidim_volunteering_institutions.decidim_organization_id = ?", @organization.id)
                                                                           .where("decidim_volunteering_institutions.status = ?", Decidim::Volunteering::Institutions::Institution.statuses[:confirmed])
          filter_by_full_text_search(institutions_query)
        end

        def filter_by_full_text_search(query)
          return query if @filters[:term].blank?

          term = @filters[:term]
          sanitized_term_for_like = ActiveRecord::Base.sanitize_sql_like(term)
          
          query.where(
            "to_tsvector('simple', name || ' ' || COALESCE(short_name, '') || ' ' || COALESCE(description::text, '')) @@ plainto_tsquery('simple', ?) OR
     LOWER(name || ' ' || COALESCE(short_name, '') || ' ' || COALESCE(description::text, '')) LIKE ?",
            term,  # Use original term for full-text search (no escaping needed)
            "%#{sanitized_term_for_like.downcase}%"  # Use escaped term for LIKE pattern
          )
        end
      end
    end
  end
end
