# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class ArchiveOffer < Decidim::Command

          def initialize(offer, user)
            @offer = offer
            @user = user
          end

          def call
            return broadcast(:invalid, :already_archived) if @offer.status_archived?
            return broadcast(:invalid, :cannot_archive_draft) if @offer.status_draft?
            return broadcast(:invalid, :invalid_status) unless archivable_status?

            Decidim.traceability.perform_action!(:archive, @offer, @user) do
              transaction do
                update_offer_status!
                destroy_revision_offers!
              end
            end

            notify_volunteers_about_archive
            notify_organizer

            broadcast(:ok, @offer)
          end

          private

          def archivable_status?
            @offer.status_verifying? ||
              @offer.status_published_verifying? ||
              @offer.status_changes_required? ||
              @offer.status_published_changes_required? ||
              @offer.status_active? ||
              @offer.status_expired?
          end

          def update_offer_status!
            @offer.status = :archived
            @offer.save!
          end

          def destroy_revision_offers!
            @offer.drafts.destroy_all
          end

          # Notify all accepted volunteers about the offer archivization
          def notify_volunteers_about_archive
            volunteers = accepted_volunteers_for_notification

            return if volunteers.empty?

            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.offers.archive_offer",
              event_class: Decidim::Volunteering::Offers::Admin::Offers::ArchiveOfferEvent,
              resource: @offer,
              affected_users: volunteers,
              extra: {
                offer_title: @offer.title
              },
              force_send: true
            )
          end

          # Get all accepted volunteers who should receive notifications
          def accepted_volunteers_for_notification
            Decidim::Volunteering::Offers::OfferApplication
              .where(decidim_volunteering_offer_id: @offer.id, application_status: "accepted")
              .includes(:user)
              .map(&:user)
              .compact
              .uniq
          end

          def notify_organizer
            Decidim::Volunteering::Offers::Admin::VerificationOfferMailer.send_offer_removal_to_organizer(@offer).deliver_later
          end

        end
      end
    end
  end
end
