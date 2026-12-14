# frozen_string_literal: true

module Decidim
  module Cms
    module KnowledgeBase
      class PublicOrganizersKnowledgeItemSearch < Decidim::Query
        include Decidim::SqlSanitizer

        def initialize(organization, filters = {}, sort = {})
          @organization = organization
          @filters = filters || {}
          @sort = sort
        end

        def query
          knowledge_item_query = filter_by_public_organizers_in_current_organization
          knowledge_item_query = filter_by_visibility_dates(knowledge_item_query)
          filter_by_full_text_search(knowledge_item_query)
        end

        def filter_by_public_organizers_in_current_organization
          Decidim::Cms::Navigations::KnowledgeItem.where(decidim_organization_id: @organization)
                                                  .status_active
                                                  .where(private: false)
                                                  .where("viewers @> ARRAY[?]::varchar[]", "organizers")
        end

        def filter_by_visibility_dates(query)
          now = Time.current
          query.where(
            "(visibility_start_date IS NULL OR visibility_start_date <= :now) AND (visibility_end_date IS NULL OR visibility_end_date >= :now)",
            now: now
          )
        end

        def filter_by_full_text_search(query)
          return query if @filters[:term].blank?

          term = @filters[:term]
          sanitized_term_for_like = ActiveRecord::Base.sanitize_sql_like(term)
          locale = safe_locale

          title_expr = localized_jsonb_search_expr("title", locale: locale)
          body_expr = localized_jsonb_search_expr("body", locale: locale)

          query = query.where(
            "to_tsvector('simple', #{title_expr} || ' ' || #{body_expr}) @@ plainto_tsquery('simple', ?)",
            term
          )
          query = query.or(
            query.where(
              "#{title_expr} ILIKE :term OR #{body_expr} ILIKE :term",
              term: "%#{sanitized_term_for_like}%"
            )
          )
          query
        end
      end
    end
  end
end
