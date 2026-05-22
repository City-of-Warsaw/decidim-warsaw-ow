module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferApplicationAffiliationForm < Decidim::Form
          include Decidim::Volunteering::Offers::VolunteerLimits

          attribute :position_ids, [Integer]
          attribute :tag_ids, [Integer]
          attribute :task_team_ids, [Integer]
          attribute :status, String

          validate :max_tags_validation
          validate :max_positions_validation
          validate :max_task_teams_validation

          def map_model(model)
            self.position_ids = model.positions.map(&:id)
            self.tag_ids = model.offer_tags.map(&:id)
            self.task_team_ids = Decidim::Volunteering::Offers::OfferTaskTeamMember
              .joins(:offer_task_team)
              .where(decidim_user_id: model.user.id)
              .where(decidim_volunteering_offer_task_teams: { decidim_volunteering_offer_id: model.offer.id })
              .pluck(:decidim_volunteering_offer_task_team_id) || []
            self.status = model.application_status
          end

          private

          def max_tags_validation
            return if tag_ids.blank?
            return unless tag_ids.compact_blank.count > MAX_TAGS_PER_VOLUNTEER

            errors.add(:tag_ids, I18n.t("decidim.volunteering.offers.admin.errors.volunteer.max_tags", max: MAX_TAGS_PER_VOLUNTEER))
          end

          def max_positions_validation
            return if position_ids.blank?
            return unless position_ids.compact_blank.count > MAX_POSITIONS_PER_VOLUNTEER

            errors.add(:position_ids, I18n.t("decidim.volunteering.offers.admin.errors.volunteer.max_positions", max: MAX_POSITIONS_PER_VOLUNTEER))
          end

          def max_task_teams_validation
            return if task_team_ids.blank?
            return unless task_team_ids.compact_blank.count > MAX_TASK_TEAMS_PER_VOLUNTEER

            errors.add(:task_team_ids, I18n.t("decidim.volunteering.offers.admin.errors.volunteer.max_task_teams", max: MAX_TASK_TEAMS_PER_VOLUNTEER))
          end
        end
      end
    end
  end
end