# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Resolves offer applications matching message recipient criteria.
        # Filtering rules:
        # - empty dimension does not narrow results
        # - OR within a dimension, AND between dimensions
        class MessageRecipientsQuery
          def self.call(offer:, application_statuses: [], position_ids: [], task_team_ids: [], offer_tag_ids: [])
            new(
              offer: offer,
              application_statuses: application_statuses,
              position_ids: position_ids,
              task_team_ids: task_team_ids,
              offer_tag_ids: offer_tag_ids
            ).query
          end

          def self.user_ids_for(offer:, application_statuses: [], position_ids: [], task_team_ids: [], offer_tag_ids: [])
            call(
              offer: offer,
              application_statuses: application_statuses,
              position_ids: position_ids,
              task_team_ids: task_team_ids,
              offer_tag_ids: offer_tag_ids
            ).map(&:decidim_user_id).uniq
          end

          def initialize(offer:, application_statuses: [], position_ids: [], task_team_ids: [], offer_tag_ids: [])
            @offer = offer
            @application_statuses = Array(application_statuses).compact_blank.map(&:to_s)
            @position_ids = normalized_ids(position_ids)
            @task_team_ids = normalized_ids(task_team_ids)
            @offer_tag_ids = normalized_ids(offer_tag_ids)
          end

          def query
            return Decidim::Volunteering::Offers::OfferApplication.none if offer.blank?

            applications = offer.applications
                                .includes(:user, :positions, :offer_application_positions, :offer_application_tags)
                                .order(:first_name, :last_name)

            applications = applications.where(application_status: application_statuses) if application_statuses.any?

            matching = applications.select { |application| matches_filters?(application) }
            wrap_relation(matching)
          end

          private

          attr_reader :offer, :application_statuses, :position_ids, :task_team_ids, :offer_tag_ids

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

          def wrap_relation(applications)
            Decidim::Volunteering::Offers::OfferApplication
              .includes(:user)
              .where(id: applications.map(&:id))
              .order(:first_name, :last_name)
          end

          def normalized_ids(ids)
            Array(ids).compact_blank.map(&:to_i)
          end
        end
      end
    end
  end
end
