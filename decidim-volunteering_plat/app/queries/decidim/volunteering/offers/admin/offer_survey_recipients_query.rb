# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferSurveyRecipientsQuery < Decidim::Query

          attr_reader :offer, :survey

          def initialize(survey)
            @survey = survey
          end

          def self.for(survey)
            new(survey).query
          end

          def query
            base_query = Decidim::User.distinct
                                      .left_outer_joins(applications: [{ offer: :task_teams }, :positions])
                                      .where(applications: { offer: survey.offer, application_status: "accepted" })

            task_teams_table = Decidim::Volunteering::Offers::OfferTaskTeam.arel_table
            application_positions_table = Decidim::Volunteering::Offers::OfferApplicationPosition.arel_table

            or_queries = []

            if survey.task_teams.size.positive? && survey.positions.size.zero?
              or_queries << task_teams_table[:id].in(survey.task_teams.ids)
                                                 .and(application_positions_table[:decidim_volunteering_offer_position_id].eq(nil))
            elsif survey.positions.size.positive? && survey.task_teams.size.zero?
              or_queries << task_teams_table[:id].eq(nil)
                                                 .and(application_positions_table[:decidim_volunteering_offer_position_id].in(survey.positions.ids))
            elsif survey.positions.size.positive? && survey.task_teams.size.positive?
              or_queries << task_teams_table[:id].in(survey.task_teams.ids)
                                                 .and(application_positions_table[:decidim_volunteering_offer_position_id].in(survey.positions.ids))

            end
            base_query = base_query.where(or_queries.reduce { |acc, query| acc.or(query) }) if or_queries.any?

            base_query
          end
        end
      end
    end
  end
end
