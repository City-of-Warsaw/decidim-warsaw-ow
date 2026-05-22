# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # A command with all the business logic that destroy an category.
        class DestroyCategory < Decidim::Command

          # Public: Initializes the command.
          #
          # category        - The category to destroy.
          # current_user - The current user.
          def initialize(category, current_user)
            @category = category
            @current_user = current_user
          end

          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid and the category is deleted.
          # - :invalid if category is assigned to some offer.
          #
          # Returns nothing.
          def call

            return broadcast(:invalid, :category_in_use) if @category.offers.any?

            @category.destroy!

            broadcast(:ok, @category)
          end
        end
      end
    end
  end
end
