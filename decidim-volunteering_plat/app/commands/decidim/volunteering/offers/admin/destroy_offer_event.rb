# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class DestroyOfferEvent < Decidim::Command
          def initialize(offer_event, user)
            @offer_event = offer_event
            @user = user
          end

          def call
            return broadcast(:finished_event) if offer_event.finished?
            return broadcast(:has_work_cards) if has_work_card_entries?

            Decidim.traceability.perform_action!(:delete, offer_event, user, extra_log_attributes) do
              transaction do
                notify_registered_users
                destroy_offer_event
              end
            end

            broadcast(:ok)
          rescue StandardError => e
            Rails.logger.error "Error destroying offer event: #{e.message}"
            broadcast(:invalid)
          end

          private

          attr_reader :offer_event, :user

          def has_work_card_entries?
            Decidim::Volunteering::WorkCardEntry
              .where(decidim_volunteering_offer_event_id: offer_event.id)
              .exists?
          end

          def notify_registered_users
            users = registered_users.to_a
            
            # Send email notifications
            users.each do |user|
              Decidim::Volunteering::Offers::Admin::OfferEventDeleteMailer
                .notify_event_deletion(user, offer_event)
                .deliver_now
            end
            
            # Send in-app notifications
            # IMPORTANT: Use offer as resource instead of offer_event because the event will be deleted
            # and all notifications with offer_event as resource would be cascade deleted
            # NOTE: Email sending is disabled in DeleteEventEvent class (email_subject returns false)
            # because we send a dedicated email via OfferEventDeleteMailer
            return if users.empty?
            
            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.events.event_deleted",
              event_class: Decidim::Volunteering::Events::Admin::Events::DeleteEventEvent,
              resource: offer_event.offer,
              affected_users: users,
              extra: {
                deleted_event_title: offer_event.title
              }
            )
          end

          def registered_users
            # Get all users registered to any blocks in this event
            Decidim::User.joins(
              applications: {
                offer_event_block_registrations: :offer_event_block
              }
            ).where(
              decidim_volunteering_offer_event_blocks: {
                decidim_volunteering_offer_event_id: offer_event.id
              },
              decidim_volunteering_offer_event_block_registrations: {
                withdrawal_at: nil
              }
            ).distinct
          end

          def destroy_offer_event
            offer_event.destroy!
          end

          def extra_log_attributes
            {
              offer: {
                id: @offer_event.offer.id,
                title: @offer_event.offer.title
              }
            }
          end
        end
      end
    end
  end
end
