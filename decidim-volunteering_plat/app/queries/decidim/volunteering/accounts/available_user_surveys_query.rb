# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Finds published surveys available for a volunteer application.
      # Audience matching mirrors admin OfferSurveyRecipientsQuery / messages / repository:
      # - empty dimension on the survey does not narrow
      # - OR within a dimension, AND between dimensions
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
          surveys = Decidim::Volunteering::Offers::OfferSurvey
                      .includes(:positions, :task_teams, :offer_tags, :questionnaire)
                      .joins(:questionnaire)
                      .where(offer:)
                      .where.not(questionnaire: { published_at: nil })
                      .where.not(questionnaire: { id: answered_questionnaire_ids })
                      .select { |survey| survey_allows_application?(survey) }

          Decidim::Volunteering::Offers::OfferSurvey.where(id: surveys.map(&:id))
        end

        private

        def survey_allows_application?(survey)
          positions_allowed?(survey) && task_teams_allowed?(survey) && tags_allowed?(survey)
        end

        def positions_allowed?(survey)
          return true if survey.positions.empty?

          (user_position_ids & survey.positions.map(&:id)).any?
        end

        def task_teams_allowed?(survey)
          return true if survey.task_teams.empty?

          (user_task_team_ids & survey.task_teams.map(&:id)).any?
        end

        def tags_allowed?(survey)
          return true if survey.offer_tags.empty?

          (user_tag_ids & survey.offer_tags.map(&:id)).any?
        end

        def answered_questionnaire_ids
          @answered_questionnaire_ids ||= Decidim::Forms::Response
                                            .user_collection(user_application.user)
                                            .pluck(:decidim_questionnaire_id)
        end

        def user_position_ids
          @user_position_ids ||= user_application.positions.pluck(:id)
        end

        def user_task_team_ids
          @user_task_team_ids ||= user_application.task_teams_for(offer).pluck(:id)
        end

        def user_tag_ids
          @user_tag_ids ||= user_application.offer_application_tags.pluck(:decidim_volunteering_offer_tag_id)
        end
      end
    end
  end
end
