# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module OfferEventsSortable
          extend ActiveSupport::Concern

          ALLOWED_SORT_DIRECTIONS = %w[asc desc ASC DESC].freeze
          
          included do
            include Decidim::VolunteeringPlat::Sortable

            helper_method :sort_options_i18n_ctx

            def sort_options_i18n_ctx
              "offer_events"
            end

            def default_sort_option
              :created_at_desc
            end

            def sort_options
              [
                :title_asc, :title_desc,
                :status_asc, :status_desc,
                :created_at_asc, :created_at_desc,
                :start_date_asc, :start_date_desc,
                :registrations_count_asc, :registrations_count_desc,
                :capacity_asc, :capacity_desc
              ]
            end

            def order(offer_events)
              safe_dir = OfferEventsSortable::ALLOWED_SORT_DIRECTIONS.include?(sort_dir.to_s) ? sort_dir : :asc
              safe_dir_sql = safe_dir.to_s.upcase

              case sort_name
              when :title
                offer_events.order("title->>'pl' #{safe_dir_sql} NULLS LAST")
              when :status
                # Use translated status names for sorting
                if safe_dir == :asc
                  offer_events.order(
                    Arel.sql("
                      CASE status 
                        WHEN 'finished' THEN '#{I18n.t("offer_events.statuses.finished", scope: "decidim.volunteering.offers.admin")}'
                        WHEN 'in_progress' THEN '#{I18n.t("offer_events.statuses.in_progress", scope: "decidim.volunteering.offers.admin")}'
                        WHEN 'upcoming' THEN '#{I18n.t("offer_events.statuses.upcoming", scope: "decidim.volunteering.offers.admin")}'
                        ELSE status
                      END ASC
                    ")
                  )
                else
                  offer_events.order(
                    Arel.sql("
                      CASE status 
                        WHEN 'finished' THEN '#{I18n.t("offer_events.statuses.finished", scope: "decidim.volunteering.offers.admin")}'
                        WHEN 'in_progress' THEN '#{I18n.t("offer_events.statuses.in_progress", scope: "decidim.volunteering.offers.admin")}'
                        WHEN 'upcoming' THEN '#{I18n.t("offer_events.statuses.upcoming", scope: "decidim.volunteering.offers.admin")}'
                        ELSE status
                      END DESC
                    ")
                  )
                end
              when :created_at
                offer_events.order(created_at: safe_dir)
              when :start_date
                offer_events.order(start_date: safe_dir)
              when :registrations
                offer_events.joins("LEFT JOIN decidim_volunteering_offer_event_blocks ON decidim_volunteering_offer_event_blocks.decidim_volunteering_offer_event_id = decidim_volunteering_offer_events.id")
                           .joins("LEFT JOIN decidim_volunteering_offer_event_block_registrations ON decidim_volunteering_offer_event_block_registrations.decidim_volunteering_offer_event_block_id = decidim_volunteering_offer_event_blocks.id")
                           .group('decidim_volunteering_offer_events.id')
                           .order("COUNT(decidim_volunteering_offer_event_block_registrations.id) #{safe_dir_sql}")
              when :capacity
                offer_events.joins("LEFT JOIN decidim_volunteering_offer_event_blocks ON decidim_volunteering_offer_event_blocks.decidim_volunteering_offer_event_id = decidim_volunteering_offer_events.id")
                           .group('decidim_volunteering_offer_events.id')
                           .order("SUM(decidim_volunteering_offer_event_blocks.capacity) #{safe_dir_sql} NULLS LAST")
              else
                offer_events.order(created_at: :desc) # default sorting
              end
            end
          end
        end
      end
    end
  end
end
