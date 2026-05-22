# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class WorkCardsQuery < Decidim::Query
          def initialize(offer, filters = {})
            @offer = offer
            @filters = filters || {}
          end

          def query
            # By default, show only non-withdrawn work cards in admin panel
            # Withdrawn cards are kept for audit trail but hidden from regular view
            work_cards_query = Decidim::Volunteering::WorkCard
                              .where(decidim_volunteering_offer_id: @offer.id)
                              .not_withdrawn
            work_cards_query = filter_by_offer_position(work_cards_query)
            work_cards_query = filter_by_task_team(work_cards_query)
            filter_by_name_or_surname_or_position_name_or_task_group_name(work_cards_query)
          end

          def filter_by_offer_position(query)
            if @filters[:offer_position]&.compact_blank.present?
              position_ids = @filters[:offer_position].map(&:to_i).compact
              if position_ids.any?
                query = query.joins("LEFT JOIN decidim_volunteering_offer_applications ON decidim_volunteering_offer_applications.decidim_user_id = decidim_volunteering_work_cards.decidim_user_id AND decidim_volunteering_offer_applications.decidim_volunteering_offer_id = decidim_volunteering_work_cards.decidim_volunteering_offer_id")
                             .joins("LEFT JOIN decidim_volunteering_offer_application_positions ON decidim_volunteering_offer_application_positions.decidim_volunteering_offer_application_id = decidim_volunteering_offer_applications.id")
                             .where(decidim_volunteering_offer_application_positions: { decidim_volunteering_offer_position_id: position_ids })
                             .distinct
              end
            end
            query
          end

          def filter_by_task_team(query)
            if @filters[:task_team]&.compact_blank.present?
              task_team_ids = @filters[:task_team].map(&:to_i).compact
              if task_team_ids.any?
                query = query.joins("LEFT JOIN decidim_volunteering_offer_task_teams_members ON decidim_volunteering_offer_task_teams_members.decidim_user_id = decidim_volunteering_work_cards.decidim_user_id")
                             .where(decidim_volunteering_offer_task_teams_members: { decidim_volunteering_offer_task_team_id: task_team_ids })
                             .distinct
              end
            end
            query
          end

          def filter_by_name_or_surname_or_position_name_or_task_group_name(query)
            return query if @filters[:search].blank?

            sanitized_term = ActiveRecord::Base.sanitize_sql_like(@filters[:search])

            @application = Decidim::Volunteering::Offers::OfferApplication.find_by(decidim_user_id: @filters[:search], decidim_volunteering_offer_id: @offer.id)

            query.joins(user: [:additional_data])
                 .joins("LEFT JOIN decidim_volunteering_offer_applications ON decidim_volunteering_offer_applications.decidim_user_id = decidim_volunteering_work_cards.decidim_user_id AND decidim_volunteering_offer_applications.decidim_volunteering_offer_id = decidim_volunteering_work_cards.decidim_volunteering_offer_id")
                 .where(
                   "decidim_volunteering_user_additional_data.first_name ILIKE :term OR " \
                   "decidim_volunteering_user_additional_data.last_name ILIKE :term OR " \
                   "decidim_volunteering_offer_applications.offer_positions ILIKE :term",
                   term: "%#{sanitized_term}%"
                 ).distinct
          end
        end
      end
    end
  end
end
