# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module RepositoryHelper

          def positions_options
            Decidim::Volunteering::Position.where(decidim_volunteering_offer_id: offer.id).map do |position|
              [translated_attribute(position.title), position.id]
            end
          end

          def share_display_value(share)
            case share["share"]
            when Decidim::Volunteering::Offers::Enums::OfferRepositoryShareOption::TASK_TEAM
              "#{t("files.task_team", scope: "decidim.volunteering.admin")}: #{share["task_team_ids"].map do |id|
                Decidim::Volunteering::Offers::OfferTaskTeam.find_by(id:)&.name
              end.compact_blank.join(", ")}"
            when Decidim::Volunteering::Offers::Enums::OfferRepositoryShareOption::POSITION
              "#{t("files.position", scope: "decidim.volunteering.admin")}: #{share["position_ids"].map do |id|
                translated_attribute(Decidim::Volunteering::Position.find_by(id:)&.title)
              end.compact_blank.join(", ")}"
            when Decidim::Volunteering::Offers::Enums::OfferRepositoryShareOption::ALL
              t("files.share_all", scope: "decidim.volunteering.admin")
            else
              t("files.share_none", scope: "decidim.volunteering.admin")
            end
          end

          def share_options
            Decidim::Volunteering::Offers::Enums::OfferRepositoryShareOption.options.map do |option|
              [t("decidim.volunteering.admin.files.share_options.#{option}"), option]
            end
          end

          def task_teams_options
            Decidim::Volunteering::Offers::OfferTaskTeam.where(decidim_volunteering_offer_id: offer.id).map do |task_team|
              [task_team.name, task_team.id]
            end
          end
        end
      end
    end
  end
end
