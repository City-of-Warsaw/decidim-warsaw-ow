# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferSurveyTaskTeam < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_survey_task_teams"

        belongs_to :offer_survey,
                   class_name: "Decidim::Volunteering::Offers::OfferSurvey",
                   foreign_key: "decidim_volunteering_offer_survey_id"
        belongs_to :task_team,
                   class_name: "Decidim::Volunteering::Offers::OfferTaskTeam",
                   foreign_key: "decidim_volunteering_offer_task_team_id"
      end
    end
  end
end
