# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Resolves accepted / in_recruitment offer volunteers matching event audience criteria.
        # Filtering rules (aligned with AvailableEventsQuery / surveys / repository share):
        # - empty dimension does not narrow results
        # - OR within a dimension, AND between dimensions
        class OfferEventRecipientsQuery < Decidim::Query
          ELIGIBLE_APPLICATION_STATUSES = %w[accepted in_recruitment].freeze

          def self.for(offer_event)
            new(
              offer: offer_event.offer,
              allowed_application_statuses: offer_event.allowed_application_statuses,
              position_ids: offer_event.positions.ids,
              task_team_ids: offer_event.task_teams.ids,
              offer_tag_ids: offer_event.offer_tags.ids
            ).query
          end

          def self.for_criteria(offer:, allowed_application_statuses: [], position_ids: [], task_team_ids: [], offer_tag_ids: [])
            new(
              offer: offer,
              allowed_application_statuses: allowed_application_statuses,
              position_ids: position_ids,
              task_team_ids: task_team_ids,
              offer_tag_ids: offer_tag_ids
            ).query
          end

          def initialize(offer:, allowed_application_statuses: [], position_ids: [], task_team_ids: [], offer_tag_ids: [])
            @offer = offer
            @allowed_application_statuses = Array(allowed_application_statuses).compact_blank.map(&:to_s)
            @position_ids = normalized_ids(position_ids)
            @task_team_ids = normalized_ids(task_team_ids)
            @offer_tag_ids = normalized_ids(offer_tag_ids)
          end

          def query
            return Decidim::User.none if offer.blank?

            eligible_applications = offer.applications
                                         .where(application_status: ELIGIBLE_APPLICATION_STATUSES)
                                         .includes(:user, :offer_application_positions, :offer_application_tags)

            matching_user_ids = eligible_applications.select { |application| matches_filters?(application) }
                                                     .map(&:decidim_user_id)
                                                     .compact
                                                     .uniq

            Decidim::User.where(id: matching_user_ids).where(deleted_at: nil)
          end

          private

          attr_reader :offer, :allowed_application_statuses, :position_ids, :task_team_ids, :offer_tag_ids

          def matches_filters?(application)
            status_allowed?(application) &&
              positions_match?(application) &&
              task_teams_match?(application) &&
              tags_match?(application)
          end

          def status_allowed?(application)
            return true if allowed_application_statuses.empty?

            allowed_application_statuses.include?(application.application_status)
          end

          def positions_match?(application)
            return true if position_ids.empty?

            application.offer_application_positions
                       .map(&:decidim_volunteering_offer_position_id)
                       .intersect?(position_ids)
          end

          def task_teams_match?(application)
            return true if task_team_ids.empty?

            application.task_teams_for(offer).pluck(:id).intersect?(task_team_ids)
          end

          def tags_match?(application)
            return true if offer_tag_ids.empty?

            application.offer_application_tags
                       .map(&:decidim_volunteering_offer_tag_id)
                       .intersect?(offer_tag_ids)
          end

          def normalized_ids(ids)
            Array(ids).compact_blank.map(&:to_i)
          end
        end
      end
    end
  end
end
