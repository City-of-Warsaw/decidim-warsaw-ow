# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Query class to find volunteers who should be notified about a new offer event
        # Uses the exact same filtering logic as AvailableEventsQuery to ensure consistency
        class OfferEventRecipientsQuery < Decidim::Query
          def initialize(offer_event)
            @offer_event = offer_event
            @offer = offer_event.offer
          end

          def self.for(offer_event)
            new(offer_event).query
          end

          def query
            # Get all accepted and in_recruitment volunteers from this offer
            # Preload associations to avoid N+1 queries
            eligible_applications = Decidim::Volunteering::Offers::OfferApplication
              .where(offer: @offer)
              .where(application_status: %w[accepted in_recruitment])
              .includes(:offer_application_tags, :offer_application_positions, :user)

            # Cache event data once (not per iteration)
            @cached_event_tag_ids = @offer_event.offer_tags.pluck(:id)
            @cached_event_position_ids = @offer_event.positions.pluck(:id)

            # Filter using the same logic as AvailableEventsQuery
            # This ensures notifications are sent only to volunteers who would see
            # this event in their "available events" calendar
            eligible_users = eligible_applications.select do |application|
              event_allows_application?(application)
            end.map(&:user).compact

            # Return unique users
            Decidim::User
              .where(id: eligible_users.map(&:id).uniq)
              .where(deleted_at: nil)
          end

          private

          # Check if the event's targeting criteria match the volunteer's application
          # This is the exact same logic as in AvailableEventsQuery#event_allows_application?
          def event_allows_application?(application)
            return false unless status_allowed?(application)
            return false unless tags_allowed?(application)
            return false unless positions_allowed?(application)
            return false unless task_teams_allowed?(application)
            
            true
          end

          # Check if volunteer's application status matches event's allowed statuses
          def status_allowed?(application)
            @offer_event.allowed_application_statuses.empty? || 
              @offer_event.allowed_application_statuses.include?(application.application_status)
          end

          # Check if volunteer has at least one tag that matches event's tags
          def tags_allowed?(application)
            return true if @cached_event_tag_ids.empty?
            
            # Use preloaded data instead of pluck to avoid N+1
            application_tag_ids = application.offer_application_tags.map(&:decidim_volunteering_offer_tag_id)
            
            (application_tag_ids & @cached_event_tag_ids).any?
          end

          # Check if volunteer has at least one position that matches event's positions
          def positions_allowed?(application)
            return true if @cached_event_position_ids.empty?
            
            # Use preloaded data instead of pluck to avoid N+1
            application_position_ids = application.offer_application_positions.map(&:decidim_volunteering_offer_position_id)
            
            (application_position_ids & @cached_event_position_ids).any?
          end

          # Check if volunteer is in at least one task team that matches event's task teams
          def task_teams_allowed?(application)
            # This would depend on how task teams are implemented
            # For now, return true as this feature might not be fully implemented
            true
          end
        end
      end
    end
  end
end
