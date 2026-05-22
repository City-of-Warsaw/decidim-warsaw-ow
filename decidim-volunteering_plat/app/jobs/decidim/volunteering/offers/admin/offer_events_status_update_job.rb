# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferEventsStatusUpdateJob < ApplicationJob
          queue_as :default

          def perform(*args)
            update_events_to_in_progress
            update_events_to_finished
          end

          private

          def update_events_to_in_progress
            # Find upcoming events that should now be in progress
            events_to_start = Decidim::Volunteering::Offers::OfferEvent
              .status_upcoming
              .where("start_date <= ?", Date.current)

            events_to_start.each do |event|
              # Check if the event should actually be in progress based on time blocks
              if should_be_in_progress?(event)
                # Use update_column to bypass validations since we're only updating status
                event.update_column(:status, :in_progress)
                Rails.logger.info "[OfferEventsStatusUpdateJob] Updated event #{event.id} to in_progress status"
              end
            end
          end

          def update_events_to_finished
            # Find in_progress events that should now be finished
            events_to_finish = Decidim::Volunteering::Offers::OfferEvent
              .status_in_progress
              .where("end_date < ?", Date.current)

            events_to_finish.each do |event|
              # Check if the event should actually be finished based on time blocks
              if should_be_finished?(event)
                # Use update_column to bypass validations since we're only updating status
                event.update_column(:status, :finished)
                Rails.logger.info "[OfferEventsStatusUpdateJob] Updated event #{event.id} to finished status"
              end
            end
          end

          def should_be_in_progress?(event)
            current_time = Time.current

            if event.has_blocks?
              # For events with blocks, check if any block has started
              event.offer_event_blocks.any? { |block| block.start_at <= current_time }
            else
              # For events without blocks, check if virtual block has started
              virtual_block = event.virtual_blocks.first
              return false unless virtual_block

              virtual_block.start_at <= current_time
            end
          end

          def should_be_finished?(event)
            current_time = Time.current

            if event.has_blocks?
              # For events with blocks, check if all blocks have ended
              event.offer_event_blocks.all? { |block| block.end_at < current_time }
            else
              # For events without blocks, check if virtual block has ended
              virtual_block = event.virtual_blocks.first
              return false unless virtual_block

              virtual_block.end_at < current_time
            end
          end
        end
      end
    end
  end
end
