# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferTaskTeamForm < Decidim::Form
          include Decidim::Volunteering::Offers::VolunteerLimits

          attribute :name, String
          attribute :task_team_members, [Integer]
          attribute :leader, Integer

          validates :name, :task_team_members, presence: true
          validates :name, length: { maximum: 100 }

          validate :unique_task_team_name
          validate :valid_leader
          validate :max_task_teams_per_offer

          def map_model(model)
            self.task_team_members = model.members.map { |member| member.user.id }
            self.leader = model.members.find(&:leader)&.user&.id
          end

          def task_team_member_checked?(member)
            task_team_members.include?(member.id)
          end

          private

          def valid_leader
            return unless leader

            return if task_team_members.include?(leader)

            errors.add(:leader, :invalid)
          end

          def unique_task_team_name
            query = Decidim::Volunteering::Offers::OfferTaskTeam
                      .where(name:)
                      .where(decidim_volunteering_offer_id: context[:offer_id])
            query = query.where.not(id: context[:task_team_id]) if context[:task_team_id].present?
            errors.add(:name, :taken) unless query.empty?
          end

          def max_task_teams_per_offer
            return if context[:task_team_id].present?
            return unless context[:offer_id]

            current_teams_count = Decidim::Volunteering::Offers::OfferTaskTeam.where(decidim_volunteering_offer_id: context[:offer_id]).count
            return unless current_teams_count >= MAX_TASK_TEAMS_PER_OFFER

            errors.add(:base, I18n.t("decidim.volunteering.offers.admin.errors.task_teams.max", max: MAX_TASK_TEAMS_PER_OFFER))
          end
        end
      end
    end
  end
end
