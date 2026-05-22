# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class UpdateOfferApplicationStatus < Decidim::Command

          def initialize(offer_application, user)
            @offer_application = offer_application
            @user = user
          end

          def call
            return broadcast(:ok) if @offer_application.read_status?

            Decidim.traceability.perform_action!(:read, @offer_application, @user) do
              transaction do
                @offer_application.update!(status: :read)
              end

              broadcast(:ok)
            end
          end
        end
      end
    end
  end
end
