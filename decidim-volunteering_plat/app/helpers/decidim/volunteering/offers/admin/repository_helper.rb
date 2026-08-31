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
            when Enums::OfferRepositoryShareOption::NARROW
              narrow_share_display_value(share)
            when Enums::OfferRepositoryShareOption::ALL
              t("files.share_all", scope: "decidim.volunteering.admin")
            else
              t("files.share_none", scope: "decidim.volunteering.admin")
            end
          end

          def share_options
            Enums::OfferRepositoryShareOption.options.map do |option|
              [t("decidim.volunteering.admin.files.share_options.#{option}"), option]
            end
          end

          def task_teams_options
            Decidim::Volunteering::Offers::OfferTaskTeam.where(decidim_volunteering_offer_id: offer.id).map do |task_team|
              [task_team.name, task_team.id]
            end
          end

          private

          def narrow_share_display_value(share)
            parts = []

            position_names = Array(share["position_ids"]).compact_blank.map do |id|
              translated_attribute(Decidim::Volunteering::Position.find_by(id:)&.title)
            end.compact_blank

            if position_names.any?
              parts << "#{t('files.position', scope: 'decidim.volunteering.admin')}: #{position_names.join(', ')}"
            end

            task_team_names = Array(share["task_team_ids"]).compact_blank.map do |id|
              Decidim::Volunteering::Offers::OfferTaskTeam.find_by(id:)&.name
            end.compact_blank

            if task_team_names.any?
              parts << "#{t('files.task_team', scope: 'decidim.volunteering.admin')}: #{task_team_names.join(', ')}"
            end

            tag_names = Array(share["offer_tag_ids"]).compact_blank.map do |id|
              Decidim::Volunteering::Offers::OfferTag.find_by(id:)&.name
            end.compact_blank

            if tag_names.any?
              parts << "#{t('files.tag', scope: 'decidim.volunteering.admin')}: #{tag_names.join(', ')}"
            end

            parts.presence&.join("; ") || t("decidim.volunteering.admin.files.share_options.narrow")
          end
        end
      end
    end
  end
end
