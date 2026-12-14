# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        # Resolves offer applications matching document generation criteria.
        # Filtering rules (accepted status only):
        # - empty position/task team section does not narrow results
        # - OR within a section, AND between sections
        # Rejected status ignores position and task team filters.
        class DocumentGenerationRecipientsQuery
          def self.call(offer:, application_status:, position_ids: [], task_team_ids: [])
            new(
              offer: offer,
              application_status: application_status,
              position_ids: position_ids,
              task_team_ids: task_team_ids
            ).query
          end

          def initialize(offer:, application_status:, position_ids: [], task_team_ids: [])
            @offer = offer
            @application_status = application_status.to_s
            @position_ids = normalized_ids(position_ids)
            @task_team_ids = normalized_ids(task_team_ids)
          end

          def query
            return Decidim::Volunteering::Offers::OfferApplication.none if offer.blank?
            return Decidim::Volunteering::Offers::OfferApplication.none if application_status.blank?

            applications = offer.applications
                                .includes(:user, :positions, :offer_application_positions)
                                .where(application_status: application_status)

            return ordered_by_name(applications).includes(:user, :positions, :offer_application_positions) if application_status == DocumentGenerationForm::STATUS_REJECTED

            applications.select { |application| matches_accepted_filters?(application) }
                        .then { |matched| wrap_relation(matched) }
          end

          private

          attr_reader :offer, :application_status, :position_ids, :task_team_ids

          def matches_accepted_filters?(application)
            positions_match?(application) && task_teams_match?(application)
          end

          def positions_match?(application)
            return true if position_ids.empty?

            application.positions.pluck(:id).intersect?(position_ids)
          end

          def task_teams_match?(application)
            return true if task_team_ids.empty?

            application.task_teams_for(offer).pluck(:id).intersect?(task_team_ids)
          end

          def wrap_relation(applications)
            Decidim::Volunteering::Offers::OfferApplicationNameOrder.relation_for(
              applications,
              attribute: :first_name,
              secondary: :last_name
            ).includes(:user)
          end

          def ordered_by_name(applications)
            Decidim::Volunteering::Offers::OfferApplicationNameOrder.order_relation(
              applications,
              attribute: :first_name,
              secondary: :last_name
            )
          end

          def normalized_ids(ids)
            Array(ids).compact_blank.map(&:to_i)
          end
        end
      end
    end
  end
end
