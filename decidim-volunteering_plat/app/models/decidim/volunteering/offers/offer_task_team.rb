module Decidim
  module Volunteering
    module Offers
      class OfferTaskTeam < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_task_teams"

        include Decidim::Loggable

        has_many :members,
                 class_name: "Decidim::Volunteering::Offers::OfferTaskTeamMember",
                 foreign_key: "decidim_volunteering_offer_task_team_id",
                 dependent: :destroy

        has_many :offer_event_task_teams, class_name: "Decidim::Volunteering::Offers::OfferEventTaskTeam", foreign_key: "decidim_volunteering_offer_task_team_id", dependent: :destroy
        has_many :offer_events, through: :offer_event_task_teams, source: :offer_event

        has_many :offer_survey_task_teams, class_name: "Decidim::Volunteering::Offers::OfferSurveyTaskTeam", foreign_key: "decidim_volunteering_offer_task_team_id", dependent: :destroy
        has_many :offer_surveys, through: :offer_survey_task_teams, source: :offer_survey

        belongs_to :offer,
                   class_name: "Decidim::Volunteering::Offer",
                   foreign_key: "decidim_volunteering_offer_id"

        def leader
          members.find_by(leader: true)
        end

        def self.ransackable_attributes(auth_object = nil)
          authorizable_ransackable_attributes
        end

        def self.log_presenter_class_for(_log)
          Decidim::Volunteering::Offers::AdminLog::OfferTaskTeamPresenter
        end
      end
    end
  end
end
