# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Query class to find volunteer's calendar past events (already registered) for a specific application
      class UserCalendarPastEventsQuery
        def initialize(application)
          @application = application
          @current_user = application&.user
        end

        def query
          return [] unless application&.user

          # Get registrations for events within this application's offer
          Decidim::Volunteering::Offers::OfferEventBlockRegistration
            .joins(:offer_application)
            .joins(offer_event_block: { offer_event: :offer })
            .includes(offer_event_block: { offer_event: :offer })
            .references(offer_event_block: { offer_event: :offer })
            .where(decidim_volunteering_offer_applications: { decidim_user_id: current_user.id })
            .where(decidim_volunteering_offers: { id: application.offer.id })
            .where(withdrawal_at: nil) # Only active registrations
            .where("decidim_volunteering_offer_event_blocks.end_at < ?", Time.zone.now)
            .order(Arel.sql("DATE(decidim_volunteering_offer_event_blocks.start_at) DESC, decidim_volunteering_offer_event_blocks.start_at ASC"))
        end

        private

        attr_reader :application, :current_user
      end
    end
  end
end
