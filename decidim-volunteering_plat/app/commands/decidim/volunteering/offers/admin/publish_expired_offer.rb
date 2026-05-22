# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class PublishExpiredOffer < Decidim::Command

          def initialize(offer, user)
            @offer = offer
            @user = user
          end

          def call
            return broadcast(:invalid, :already_active) if @offer.status_active?

            Decidim.traceability.perform_action!(:expire, @offer, @user) do
              transaction do
                update_offer_status!
              end
            end

            broadcast(:ok, @offer)
          end

          private

          def update_offer_status!
            @offer.status = :published
            @offer.save!
          end
        end
      end
    end
  end
end
