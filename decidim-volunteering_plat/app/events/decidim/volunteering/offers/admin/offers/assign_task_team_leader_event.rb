# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module Offers
          # Event triggered when a volunteer is assigned as a team leader
          # This notifies the volunteer about the leader assignment
          #
          # IMPORTANT: Uses offer as resource to avoid cascade deletion
          class AssignTaskTeamLeaderEvent < Decidim::Events::SimpleEvent
            def notification_title
              I18n.t(
                "decidim.admin.volunteering.offers.task_teams.notifications.user_assigned_as_team_leader.title_and_body",
                title: title_text,
                body: body_text
              )
            end

            private

            def title_text
              I18n.t("decidim.admin.volunteering.offers.task_teams.notifications.user_assigned_as_team_leader.title")
            end

            def body_text
              I18n.t(
                "decidim.admin.volunteering.offers.task_teams.notifications.user_assigned_as_team_leader.body",
                task_team_name: prepared_task_team_name,
                offer_title: prepared_offer_title
              )
            end

            def prepared_task_team_name
              name = extra[:task_team_name]
              content_tag(:q, name, class: "font-bold")
            end

            def prepared_offer_title
              title = extra[:offer_title] || resource.title
              content_tag(:q, translated_attribute(title), class: "font-bold")
            end
          end
        end
      end
    end
  end
end
