# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Command to get unique user IDs from all registrations in an event
        class GetEventRegistrationRecipients < Decidim::Command
          # Initializes the command.
          #
          # offer_event - The offer event to get registrations from
          def initialize(offer_event)
            @offer_event = offer_event
          end

          # Gets the unique user IDs from all active registrations in this event.
          #
          # Broadcasts :ok with user IDs if found, :no_registrations if none found.
          def call
            unique_user_ids = get_unique_user_ids
            
            if unique_user_ids.any?
              broadcast(:ok, unique_user_ids)
            else
              broadcast(:no_registrations)
            end
          end

          private

          attr_reader :offer_event

          def get_unique_user_ids
            offer_event.registrations
                      .joins(:offer_application)
                      .where(withdrawal_at: nil) # only active registrations
                      .pluck('decidim_volunteering_offer_applications.decidim_user_id')
                      .uniq
          end
        end
      end
    end
  end
end
