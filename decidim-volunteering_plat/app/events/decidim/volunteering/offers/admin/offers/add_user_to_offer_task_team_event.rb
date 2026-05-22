# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module Offers
          # Event triggered when a volunteer is added to a new task team
          # This notifies the volunteer about the assignment
          #
          # IMPORTANT: Uses offer as resource to avoid cascade deletion
          class AddUserToOfferTaskTeamEvent < Decidim::Events::SimpleEvent
            def notification_title
              I18n.t(
                "decidim.admin.volunteering.offers.task_teams.notifications.user_added_to_task_team.title_and_body",
                title: title_text,
                body: body_text
              )
            end

            private

            def title_text
              I18n.t("decidim.admin.volunteering.offers.task_teams.notifications.user_added_to_task_team.title")
            end

            def body_text
              I18n.t(
                "decidim.admin.volunteering.offers.task_teams.notifications.user_added_to_task_team.body",
                offer_title: prepared_offer_title
              )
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
