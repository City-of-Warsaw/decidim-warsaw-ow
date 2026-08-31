# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class PublicGroupsOffers < Decidim::Query

        include Decidim::Volunteering::Offers::OffersFilteringHelper
        include Decidim::SqlSanitizer

        def initialize(organization, filters = {}, sort = {})
          @organization = organization
          @filters = filters || {}
          @sort = sort
        end

        def query
          offers_query = filter_by_published_in_current_organization
          offers_query = filter_by_full_text_search(offers_query)
          offers_query = filter_by_category(offers_query)
          offers_query = filter_by_age(offers_query)
          offers_query = filter_by_district(offers_query)
          offers_query = filter_by_offer_type(offers_query)
          offers_query = filter_by_format_type(offers_query)
          filter_by_recipient(offers_query)
        end

        def filter_by_published_in_current_organization
          Decidim::Volunteering::Offers::OrganizationActiveOffers.new(@organization).query
        end

        def filter_by_age(query)
          query = query.where("volunteer_age IS NULL OR volunteer_age <= ?", age_from_filter_key(@filters[:age])) if @filters[:age].presence
          query
        end

        def filter_by_category(query, group_by_offer = true)
          query = query.joins(:categories)
                       .where("decidim_volunteering_offer_categories.title ->> '#{safe_locale}' IN (?)", @filters[:category].compact_blank) if @filters[:category].presence
          query = query.group("decidim_volunteering_offers.id") if group_by_offer
          query
        end

        def filter_by_district(query)
          if @filters[:district]&.member?("all")
            query = query.where("address_district IN (:districts) OR districts && ARRAY[:districts]::varchar[]", districts: Decidim::VolunteeringPlat::Districts.districts.map(&:first))
          end
          if @filters[:district].presence && !@filters[:district].member?("all")
            query = query.where("address_district IN (:districts) OR districts && ARRAY[:districts]::varchar[]", districts: @filters[:district].compact_blank)
          end
          query
        end

        def filter_by_offer_type(query)
          query = query.where("offer_types && ARRAY[?]::varchar[]", @filters[:offer_type]) if @filters[:offer_type].presence
          query
        end

        def filter_by_recipient(query)
          query = query.group_offer
          query = query.where("recipients && ARRAY[?]::varchar[]", @filters[:recipient]) if @filters[:recipient].presence
          query
        end

        def filter_by_format_type(query)
          selected = Array(@filters[:format_type]).compact_blank
          return query if selected.blank?

          location_types = []

          # New buckets
          location_types.push("exact_address", "districts") if selected.member?("on_site")
          location_types << "online" if selected.member?("online")
          location_types << "away" if selected.member?("away")

          # Backward compatibility for old links/bookmarks.
          # Historically "in_person" meant "everything except online".
          location_types.push("exact_address", "districts", "away") if selected.member?("in_person")

          query.where(location_type: location_types.uniq)
        end

        def filter_by_full_text_search(query)
          return query if @filters[:term].blank?

          term = @filters[:term]
          sanitized_term_for_like = ActiveRecord::Base.sanitize_sql_like(term)
          locale = safe_locale

          title_expr = localized_jsonb_search_expr("title", table: "decidim_volunteering_offers", locale: locale)
          desc_expr = localized_jsonb_search_expr("description", table: "decidim_volunteering_offers", locale: locale)

          query_with_institution = query.joins(:institution).where(
            "to_tsvector('simple', #{title_expr} || ' ' || #{desc_expr} || ' ' || COALESCE(decidim_volunteering_institutions.name, '') || ' ' || COALESCE(decidim_volunteering_institutions.short_name, '')) @@ plainto_tsquery('simple', ?)",
            term
          ).select("decidim_volunteering_offers.*").distinct

          query_with_institution = query_with_institution.or(
            query.joins(:institution).where(
              "#{title_expr} ILIKE :term OR #{desc_expr} ILIKE :term OR decidim_volunteering_institutions.name ILIKE :term OR decidim_volunteering_institutions.short_name ILIKE :term",
              term: "%#{sanitized_term_for_like}%"
            ).select("decidim_volunteering_offers.*").distinct
          )

          query_with_institution
        end
      end
    end
  end
end
