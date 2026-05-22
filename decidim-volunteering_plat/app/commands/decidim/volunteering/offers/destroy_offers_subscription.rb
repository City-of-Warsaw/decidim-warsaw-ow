# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class DestroyOffersSubscription < Decidim::Command

        def initialize(subscription)
          @subscription = subscription
        end

        def call
          transaction do
            @subscription.destroy!
          end

          broadcast(:ok)
        end
      end
    end
  end
end
