# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class UpdateEventVisitsCount < Decidim::Command

        # Initializes the UpdateOfferVisitCount command
        #
        # offer_id  - offer ID
        def initialize(event_id)
          @event_id = event_id
        end

        # Executes the command. Broadcasts these events:
        #
        # :ok when visits counter has been updated successfully
        def call
          Decidim::Volunteering::Event.increment_counter(:visits, @event_id)

          broadcast(:ok)
        end
      end
    end
  end
end
