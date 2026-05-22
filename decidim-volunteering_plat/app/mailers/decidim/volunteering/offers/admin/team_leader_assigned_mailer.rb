# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class TeamLeaderAssignedMailer < Decidim::ApplicationMailer
          include Decidim::TranslationsHelper
          include ActionView::Helpers::SanitizeHelper
          include Decidim::ApplicationHelper

          helper Decidim::ResourceHelper
          helper Decidim::TranslationsHelper
          helper Decidim::ApplicationHelper

          ## EMAIL_OFERTA_LIDER_W
          def send_team_leader_assigned_email(user, task_team)
            with_user(user) do
              @user = user
              @organization = user.organization
              @task_team = task_team
              @offer = task_team.offer
              @offer_title = translated_attribute(@offer.title)
              @application = user.applications.find_by(offer: @offer)

              subject = I18n.t("subject", scope: "decidim.volunteering.offers.mailer.team_leader_assigned")
              mail(to: user.email, subject:)
            end
          end
        end
      end
    end
  end
end
