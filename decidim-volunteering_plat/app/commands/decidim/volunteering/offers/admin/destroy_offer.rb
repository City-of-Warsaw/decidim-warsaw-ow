# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # A command with all the business logic that destroy an offer.
        class DestroyOffer < Decidim::Command
          include ::Decidim::MultipleAttachmentsMethods
          include ::Decidim::GalleryMethods

          # Public: Initializes the command.
          #
          # offer        - The offer to destroy.
          # current_user - The current user.
          def initialize(offer, current_user)
            @offer = offer
            @current_user = current_user
          end

          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid and the offer is deleted.
          #
          # Returns nothing.
          def call
            @offer.destroy!

            broadcast(:ok, @offer)
          end
        end
      end
    end
  end
end
