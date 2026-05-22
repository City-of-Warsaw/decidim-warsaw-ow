# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      class AvailableUserSurveysQuery < Decidim::Query

        attr_reader :offer, :user_application

        def initialize(user_application)
          @offer = user_application.offer
          @user_application = user_application
        end

        def self.for(user_application)
          new(user_application).query
        end

        def query
          base_query = Decidim::Volunteering::Offers::OfferSurvey
                         .distinct
                         .joins(:questionnaire)
                         .left_outer_joins(:offer_survey_task_teams, :offer_survey_positions)

          task_teams_table = Decidim::Volunteering::Offers::OfferSurveyTaskTeam.arel_table
          positions_table = Decidim::Volunteering::Offers::OfferSurveyPosition.arel_table

          or_queries = [
            task_teams_table[:decidim_volunteering_offer_task_team_id].eq(nil).and(positions_table[:decidim_volunteering_offer_position_id].eq(nil))
          ]

          if user_task_teams.any?
            or_queries << task_teams_table[:decidim_volunteering_offer_task_team_id]
                            .in(user_task_teams.pluck(:decidim_volunteering_offer_task_team_id))
                            .and(positions_table[:decidim_volunteering_offer_position_id].eq(nil))
          end

          if user_positions.any?
            or_queries << task_teams_table[:decidim_volunteering_offer_task_team_id]
                            .eq(nil)
                            .and(positions_table[:decidim_volunteering_offer_position_id].in(user_positions.pluck(:id)))
          end

          if user_task_teams.any? && user_positions.any?
            or_queries << task_teams_table[:decidim_volunteering_offer_task_team_id]
                            .in(user_task_teams.pluck(:decidim_volunteering_offer_task_team_id))
                            .and(positions_table[:decidim_volunteering_offer_position_id].in(user_positions.pluck(:id)))
          end

          base_query = base_query.where(or_queries.reduce { |acc, query| acc.or(query) })

          base_query
            .where(offer:)
            .where.not(questionnaire: { published_at: nil })
            .where.not(questionnaire: { id: Decidim::Forms::Answer.user_collection(user_application.user)
                                                                  .pluck(:decidim_questionnaire_id) })
        end

        private

        def user_positions
          @user_positions ||= user_application.positions
        end

        def user_task_teams
          @user_task_teams ||= user_application.user.task_teams_for(offer)
        end
      end
    end
  end
end
