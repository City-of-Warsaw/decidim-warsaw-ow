module Decidim
  module Volunteering
    module Offers
      class OfferTaskTeamMember < ApplicationRecord

        self.table_name = "decidim_volunteering_offer_task_teams_members"

        belongs_to :offer_task_team,
                   class_name: "Decidim::Volunteering::Offers::OfferTaskTeam",
                   foreign_key: "decidim_volunteering_offer_task_team_id"

        belongs_to :user,
                   class_name: "Decidim::User",
                   foreign_key: "decidim_user_id"
      end
    end
  end
end
