# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module Offers
          class DeleteOfferTaskTeamEvent < Decidim::Events::SimpleEvent
            include Decidim::Events::NotificationEvent

            def notification_title
              I18n.t("decidim.admin.volunteering.offers.task_teams.notifications.task_team_deleted", name: extra["task_team_name"])
            end
          end
        end
      end
    end
  end
end
