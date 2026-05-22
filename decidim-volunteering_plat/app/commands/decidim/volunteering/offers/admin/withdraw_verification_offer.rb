# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class WithdrawVerificationOffer < Decidim::Command

          def initialize(offer, user)
            @offer = offer
            @user = user
          end

          def call
            return broadcast(:invalid, :invalid_status) unless @offer.status_verifying? || @offer.status_published_verifying?

            Decidim.traceability.perform_action!(:archive, @offer, @user) do
              transaction do
                update_offer_status!
              end
            end

            broadcast(:ok, @offer)
          end

          private

          def update_offer_status!
            if @offer.status_verifying?
              # When organizer withdraws verification of a never-published offer,
              # set status to draft (invisible to admin).
              # When admin withdraws, set to changes_required.
              @offer.status = @user.organizer? ? :draft : :changes_required
            elsif @offer.status_published_verifying?
              # Published offers always go to published_changes_required, never to draft
              @offer.status = :published_changes_required
            end
            @offer.save!
          end

        end
      end
    end
  end
end
