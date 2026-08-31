# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Query class to find available events for a volunteer within a specific application
      class AvailableEventsQuery
        def initialize(application)
          @application = application
          @current_user = application&.user
        end

        def query
          return Decidim::Volunteering::Offers::OfferEvent.none unless application&.user
          return Decidim::Volunteering::Offers::OfferEvent.none unless %w(accepted in_recruitment).member?(application.application_status)

          # Get available events from the offer this application belongs to
          available_events = Decidim::Volunteering::Offers::OfferEvent
            .joins(:offer)
            .where(decidim_volunteering_offer_id: application.offer.id)
            .where("sign_up_start_date <= ? AND sign_up_end_date >= ?", Time.current, Time.current)
            .where(status: [Decidim::Volunteering::Offers::OfferEvent.statuses[:upcoming], Decidim::Volunteering::Offers::OfferEvent.statuses[:in_progress]])
            .where.not(id: already_registered_event_ids)

          # Filter by event targeting criteria
          filtered_events = available_events.select do |event|
            event_allows_application?(event, application)
          end

          # Convert back to ActiveRecord relation
          event_ids = filtered_events.map(&:id)
          final_events = Decidim::Volunteering::Offers::OfferEvent
            .where(id: event_ids)
            .includes(:offer, :offer_event_blocks)
            .order(:start_date)

          final_events
        end

        private

        attr_reader :application, :current_user

        def event_allows_application?(event, application)
          # Check application status targeting
          return false unless status_allowed?(event, application)
          
          # Check tags targeting
          return false unless tags_allowed?(event, application)
          
          # Check positions targeting
          return false unless positions_allowed?(event, application)
          
          # Check task teams targeting (if applicable)
          return false unless task_teams_allowed?(event, application)
          
          true
        end

        def status_allowed?(event, application)
          event.allowed_application_statuses.empty? || 
            event.allowed_application_statuses.include?(application.application_status)
        end

        def tags_allowed?(event, application)
          return true if event.offer_tags.empty?
          
          application_tag_ids = application.offer_application_tags.pluck(:decidim_volunteering_offer_tag_id)
          event_tag_ids = event.offer_tags.pluck(:id)
          
          (application_tag_ids & event_tag_ids).any?
        end

        def positions_allowed?(event, application)
          return true if event.positions.empty?
          
          application_position_ids = application.offer_application_positions.pluck(:decidim_volunteering_offer_position_id)
          event_position_ids = event.positions.pluck(:id)
          
          (application_position_ids & event_position_ids).any?
        end

        def task_teams_allowed?(event, application)
          return true if event.task_teams.empty?

          application_task_team_ids = application.task_teams_for(application.offer).pluck(:id)
          event_task_team_ids = event.task_teams.pluck(:id)

          (application_task_team_ids & event_task_team_ids).any?
        end

        def already_registered_event_ids
          # Get events where user is already registered
          registered_block_ids = Decidim::Volunteering::Offers::OfferEventBlockRegistration
            .joins(:offer_application)
            .where(decidim_volunteering_offer_applications: { decidim_user_id: current_user.id })
            .where(withdrawal_at: nil)
            .pluck(:decidim_volunteering_offer_event_block_id)

          # Get unique event IDs from registered blocks
          event_ids_with_registrations = Decidim::Volunteering::Offers::OfferEventBlock
            .where(id: registered_block_ids)
            .pluck(:decidim_volunteering_offer_event_id)
            .uniq

          # Determine which events to exclude based on registration status
          events_to_exclude = []
          
          # Load all events in one query to avoid N+1
          events = Decidim::Volunteering::Offers::OfferEvent
            .where(id: event_ids_with_registrations)
            .includes(:offer_event_blocks)
            .index_by(&:id)

          event_ids_with_registrations.each do |event_id|
            event = events[event_id]
            next unless event
            
            # Case 1: Event doesn't allow multiple block registrations (or has no blocks)
            # -> Exclude if volunteer has any registration
            unless event.allows_multiple_block_registrations?
              events_to_exclude << event_id
              next
            end
            
            # Case 2: Event allows multiple block registrations
            # -> Only exclude if volunteer registered for ALL available blocks
            event_block_ids = event.offer_event_blocks.map(&:id)
            user_registered_block_ids = registered_block_ids & event_block_ids
            total_blocks_count = event_block_ids.count
            
            # Exclude event if volunteer registered for all blocks
            if user_registered_block_ids.count >= total_blocks_count && total_blocks_count > 0
              events_to_exclude << event_id
            end
          end

          events_to_exclude
        end
      end
    end
  end
end
