# frozen_string_literal: true

module Decidim
  module Bulletin
    module Admin
      module ListSubscriptions
        # A command with all the business logic to delete a subscription (unsubscribe)
        class DeleteListSubscriptionCommand < Decidim::Command
          # Public: Initializes the command.
          #
          # subscription - The subscription to delete
          def initialize(subscription)
            @subscription = subscription
          end

          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid and the subscription is unsubscribed.
          # - :invalid if there was an error during unsubscription.
          #
          # Returns nothing.
          def call
            return broadcast(:invalid) unless subscription

            unsubscribe!
            broadcast(:ok)
          rescue StandardError => e
            broadcast(:invalid, e.message)
          end

          private

          attr_reader :subscription

          def unsubscribe!
            subscription.update!(unsubscribed_at: Date.current)
          end
        end
      end
    end
  end
end
