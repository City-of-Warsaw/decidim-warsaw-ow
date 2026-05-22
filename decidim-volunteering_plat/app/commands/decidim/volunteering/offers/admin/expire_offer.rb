# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class ExpireOffer < Decidim::Command

          def initialize(offer, user)
            @offer = offer
            @user = user
          end

          def call
            return broadcast(:invalid, :already_expired) if @offer.status_expired? || (@offer.visibility_end_date.present? && @offer.visibility_end_date <= Time.zone.now)
            return broadcast(:invalid, :invalid_status) unless expirable_status?

            Decidim.traceability.perform_action!(:expire, @offer, @user) do
              transaction do
                update_offer_status!
                destroy_revision_offers!
              end
            end

            broadcast(:ok, @offer)
          end

          private

          def expirable_status?
            @offer.status_active? || 
            @offer.status_verifying? || 
            @offer.status_published_verifying? ||
            @offer.status_published_changes_required?
          end

          def update_offer_status!
            @offer.status = :expired
            @offer.visibility_end_date = Time.zone.now
            @offer.save!
          end

          def destroy_revision_offers!
            @offer.drafts.destroy_all
          end

        end
      end
    end
  end
end
