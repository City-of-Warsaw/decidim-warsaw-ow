# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Resolves accepted offer volunteers matching survey audience criteria.
        # Filtering rules (aligned with messages / repository share):
        # - empty dimension does not narrow results
        # - OR within a dimension, AND between dimensions
        class OfferSurveyRecipientsQuery < Decidim::Query
          def self.for(survey)
            new(
              offer: survey.offer,
              position_ids: survey.positions.ids,
              task_team_ids: survey.task_teams.ids,
              offer_tag_ids: survey.offer_tags.ids
            ).query
          end

          def self.for_criteria(offer:, position_ids: [], task_team_ids: [], offer_tag_ids: [])
            new(
              offer: offer,
              position_ids: position_ids,
              task_team_ids: task_team_ids,
              offer_tag_ids: offer_tag_ids
            ).query
          end

          def initialize(offer:, position_ids: [], task_team_ids: [], offer_tag_ids: [])
            @offer = offer
            @position_ids = normalized_ids(position_ids)
            @task_team_ids = normalized_ids(task_team_ids)
            @offer_tag_ids = normalized_ids(offer_tag_ids)
          end

          def query
            return Decidim::User.none if offer.blank?

            accepted_applications = offer.applications
                                         .where(application_status: "accepted")
                                         .includes(:user, :positions, :offer_application_positions, :offer_application_tags)

            matching_user_ids = accepted_applications.select { |application| matches_filters?(application) }
                                                     .map(&:decidim_user_id)
                                                     .uniq

            Decidim::User.where(id: matching_user_ids)
          end

          private

          attr_reader :offer, :position_ids, :task_team_ids, :offer_tag_ids

          def matches_filters?(application)
            positions_match?(application) && task_teams_match?(application) && tags_match?(application)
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
