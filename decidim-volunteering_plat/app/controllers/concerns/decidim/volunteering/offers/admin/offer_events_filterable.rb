# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module OfferEventsFilterable
          extend ActiveSupport::Concern

          included do
            include Decidim::Volunteering::Admin::Filterable

            def base_query
              offer_events
            end

            def query
              @query ||= offer_events.ransack(
                params[:q],
                auth_object: :admin
              )
            end

            def filtered_collection
              query.result.includes(:offer_event_blocks)
            end

            def offer_events
              @offer_events_collection ||= @offer.offer_events.with_registrations_count
            end

            def applied_filter?
              ransack_params.slice(*filters).any? do |_, value|
                if value.is_a?(Array)
                  value.compact_blank.present?
                else
                  value.present?
                end
              end
            end

            def filters
              [
                :title_or_description_cont,
                :status_eq,
                :positions_id_in,
                :offer_tags_id_in,
                :task_teams_id_in
              ]
            end

            def status_filter_values
              [
                [I18n.t("offer_events.statuses.upcoming", scope: "decidim.volunteering.offers.admin"), "upcoming"],
                [I18n.t("offer_events.statuses.in_progress", scope: "decidim.volunteering.offers.admin"), "in_progress"],
                [I18n.t("offer_events.statuses.finished", scope: "decidim.volunteering.offers.admin"), "finished"]
              ]
            end

            def blocks_filter_values
              [
                [I18n.t("offer_events.filters.with_blocks", scope: "decidim.volunteering.offers.admin"), true],
                [I18n.t("offer_events.filters.without_blocks", scope: "decidim.volunteering.offers.admin"), false]
              ]
            end

            def position_filter_values
              @offer.positions.map do |position|
                [translated_attribute(position.title), position.id]
              end
            end

            def tag_filter_values
              @offer.offer_tags.map do |tag|
                [tag.name, tag.id]
              end
            end

            def task_team_filter_values
              @offer.task_teams.map do |task_team|
                [task_team.name, task_team.id]
              end
            end
          end
        end
      end
    end
  end
end
