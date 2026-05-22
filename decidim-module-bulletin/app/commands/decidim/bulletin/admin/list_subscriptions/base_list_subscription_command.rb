# frozen_string_literal: true

module Decidim
  module Bulletin
    module Admin
      module ListSubscriptions
        # Base command with common functionality for bulletin list subscription operations
        class BaseListSubscriptionCommand < Decidim::Command
          # Public: Initializes the command.
          #
          # form       - A form object with the params.
          # list       - The bulletin list for the subscription
          # subscription - The subscription to update (optional)
          def initialize(form, list, subscription = nil)
            @form = form
            @list = list
            @subscription = subscription
          end

          protected

          attr_reader :form, :list, :subscription
        end
      end
    end
  end
end
