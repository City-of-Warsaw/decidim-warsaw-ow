# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Query class to find volunteer's calendar events (already registered) for a specific application
      class UserCalendarEventsQuery
        def initialize(application)
          @application = application
          @current_user = application&.user
        end

        def query
          return [] unless application&.user
          
          # Get registrations for events within this application's offer
          user_registrations = Decidim::Volunteering::Offers::OfferEventBlockRegistration
            .joins(:offer_application)
            .joins(offer_event_block: { offer_event: :offer })
            .where(decidim_volunteering_offer_applications: { decidim_user_id: current_user.id })
            .where(decidim_volunteering_offers: { id: application.offer.id })
            .where(withdrawal_at: nil) # Only active registrations
            .where("decidim_volunteering_offer_event_blocks.end_at >= ?", Time.zone.now)
            .order(start_at: :asc)
            .includes(offer_event_block: { offer_event: :offer })

          # Group by events and get upcoming events only
          upcoming_events = []
          
          user_registrations.group_by { |reg| reg.offer_event_block.offer_event }.each do |event, registrations|
            # Only include upcoming events (not finished)
            next if event.status == "finished"
            next if event.end_date < Date.current

            upcoming_events << {
              event: event,
              registrations: registrations,
              registered_blocks: registrations.map(&:offer_event_block)
            }
          end

          # Sort by event date
          upcoming_events.sort_by { |item| item[:event].start_date }
        end

        private

        attr_reader :application, :current_user
      end
    end
  end
end
