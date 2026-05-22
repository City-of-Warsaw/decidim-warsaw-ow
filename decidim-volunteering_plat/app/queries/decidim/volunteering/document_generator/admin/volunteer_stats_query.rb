# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        # Query class for retrieving volunteer statistics for document generation
        class VolunteerStatsQuery
          def initialize(offer)
            @offer = offer
          end

          def accepted_volunteers_count
            return 0 unless @offer.present?
            
            @offer.applications.where(application_status: 'accepted').count
          end

          def rejected_volunteers_count
            return 0 unless @offer.present?
            
            @offer.applications.where(application_status: 'rejected').count
          end

          def volunteers_count_for_task_team(task_team)
            return 0 unless @offer.present? && task_team.present?
            
            # Get user IDs for this task team
            user_ids = Decidim::Volunteering::Offers::OfferTaskTeamMember
              .where(decidim_volunteering_offer_task_team_id: task_team.id)
              .pluck(:decidim_user_id)
            
            # Count accepted applications that belong to task team members
            @offer.applications
                  .where(decidim_user_id: user_ids, application_status: 'accepted')
                  .count
          end

          def volunteers_count_for_position(position)
            return 0 unless @offer.present? && position.present?
            
            # Get position applications first, then filter by accepted status
            position_application_ids = Decidim::Volunteering::Offers::OfferApplicationPosition
              .where(decidim_volunteering_offer_position_id: position.id)
              .pluck(:decidim_volunteering_offer_application_id)
            
            # Count accepted applications for this position
            @offer.applications
                  .where(id: position_application_ids, application_status: 'accepted')
                  .count
          end

          private

          attr_reader :offer
        end
      end
    end
  end
end
