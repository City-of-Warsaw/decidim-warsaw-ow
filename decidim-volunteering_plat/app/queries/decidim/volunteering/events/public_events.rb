# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class PublicEvents < Decidim::Query

        include EventsFilteringHelper
        include Decidim::SqlSanitizer

        def initialize(organization, filters = {})
          @organization = organization
          @filters = filters || {}
        end

        def query
          query = filter_by_published_in_current_organization
          query = filter_by_full_text_search(query)
          query = filter_by_recipient(query)
          query = filter_by_category(query)
          query = filter_by_format(query)
          query = filter_by_dates(query)
          query = filter_by_age(query)
          query.order(event_start_date: :asc)
        end

        def filter_by_published_in_current_organization
          Decidim::Volunteering::Event
            .where(organization: @organization)
            .where(event_status: Event::EVENT_STATUS_ACTIVE)
            .where("registration_start_date <= :current_date AND registration_end_date >= :current_date", current_date: Time.zone.now)
        end

        def filter_by_recipient(query)
          query
        end

        def filter_by_age(query)
          query = query.where("age IS NULL OR age <= ?", age_from_filter_key(@filters[:age])) if @filters[:age].presence
          query
        end

        def filter_by_category(query)
          query = query.where("main_category IN (?) OR categories && ARRAY[?]::varchar[]", @filters[:category].compact_blank, @filters[:category].compact_blank) if @filters[:category].presence
          query
        end

        def filter_by_format(query)
          if @filters[:form].presence
            online = @filters[:form].member?("online")
            in_person = @filters[:form].member?("in_person")
            query = query.where("in_person = ? OR online = ?", in_person, online) unless online && in_person
          end
          query
        end

        def filter_by_dates(query)
          if @filters[:start_date].presence && is_valid_date?(@filters[:start_date])
            start_date = Time.zone.parse(@filters[:start_date])
            query = query.where("event_start_date >= :start_date OR (event_start_date < :start_date  AND event_end_date >= :start_date)", start_date:)
          end

          if @filters[:end_date].presence && is_valid_date?(@filters[:end_date])
            end_date = Time.zone.parse(@filters[:end_date])
            end_date = end_date.end_of_day
            query = query.where("event_end_date <= :end_date OR (event_start_date <= :end_date AND event_end_date > :end_date)", end_date:)
          end
          query
        end

        def filter_by_full_text_search(query)
          return query if @filters[:term].blank?

          term = @filters[:term]
          sanitized_term_for_like = ActiveRecord::Base.sanitize_sql_like(term)
          locale = safe_locale

          title_expr = localized_jsonb_search_expr("title", locale: locale)
          desc_expr = localized_jsonb_search_expr("description", locale: locale)
          text_expr = "#{title_expr} || ' ' || #{desc_expr} || ' ' || #{ORGANIZER_NAME_EXPR}"

          query.where(
            "to_tsvector('simple', #{text_expr}) @@ plainto_tsquery('simple', ?) OR LOWER(#{text_expr}) LIKE ?",
            term,
            "%#{sanitized_term_for_like.downcase}%"
          )
        end

        # WUM-2836: requirement 4.4.5, events are found also by the organizer (partner organization of the author).
        ORGANIZER_NAME_EXPR = <<~SQL.squish
          COALESCE((SELECT partner_organizations.name
                    FROM decidim_volunteering_user_additional_data additional_data
                    JOIN decidim_volunteering_partner_organizations partner_organizations
                      ON partner_organizations.id = additional_data.decidim_volunteering_partner_organization_id
                    WHERE additional_data.decidim_user_id = decidim_volunteering_events.decidim_user_id
                    LIMIT 1), '')
        SQL
      end
    end
  end
end
