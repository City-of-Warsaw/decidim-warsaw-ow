module Decidim
  module Volunteering
    module Offers
      module Admin
        class BulkDeleteCreateWorkCards < Decidim::Command
          def initialize(offer, current_user, user_ids)
            @offer = offer
            @current_user = current_user
            @user_ids = user_ids
          end

          def call
            transaction do
              @user_ids.each do |user_id|
                # Mark existing non-withdrawn work card as withdrawn instead of deleting
                existing_card = Decidim::Volunteering::WorkCard.not_withdrawn.find_by(decidim_volunteering_offer_id: @offer.id, decidim_user_id: user_id)
                if existing_card
                  Decidim.traceability.update!(existing_card, @current_user, { withdrawn: true }, {})
                  # send_work_card_deleted_notification(@offer, existing_card.user)
                end
                create_work_card(user_id)
              end
            end
            broadcast(:ok, @offer)
          end

          private

          def create_work_card(user_id)
            # Get next version number for this user and offer
            next_version = Decidim::Volunteering::WorkCard.next_version_for(user_id, @offer.id)
            @attributes = {
              decidim_volunteering_offer_id: @offer.id,
              decidim_user_id: user_id,
              version: next_version
            }
            user = Decidim::User.find(user_id)
            @new_work_card = Decidim.traceability.create!(Decidim::Volunteering::WorkCard, @current_user, @attributes, extra_log_attributes(user))
            send_work_card_created_notification(@new_work_card)
            @application = Decidim::Volunteering::Offers::OfferApplication.find_by(decidim_user_id: user_id, decidim_volunteering_offer_id: @offer.id)
            @offer_events = Decidim::Volunteering::Offers::OfferEventBlockRegistration
                            .joins(:offer_application)
                            .joins(offer_event_block: { offer_event: :offer })
                            .where(decidim_volunteering_offer_applications: { decidim_user_id: user_id })
                            .where(decidim_volunteering_offers: { id: @application.offer.id })
                            .where(withdrawal_at: nil) # Only active registrations
                            .includes(offer_event_block: { offer_event: :offer })
            return @new_work_card unless @offer_events.any?

            @entries_from_offer_events = @offer_events.map do |offer_event|
              @attributes = {
                event_name: offer_event.offer_event_block.title,
                work_card_id: @new_work_card.id,
                decidim_volunteering_offer_event_id: offer_event.offer_event_block.decidim_volunteering_offer_event_id,
                start_date: offer_event.offer_event_block.start_at,
                end_date: offer_event.offer_event_block.end_at,
                hours: 0,
                addition_method: "automatic"
              }
              Decidim.traceability.create!(Decidim::Volunteering::WorkCardEntry, @current_user, @attributes, extra_log_attributes(user))
            end
            @new_work_card
          end

          def send_work_card_deleted_notification(offer, user)
            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.offers.work_card_deleted",
              event_class: Decidim::Volunteering::Offers::Admin::Offers::WorkCardDeletedEvent,
              resource: offer,
              affected_users: [user],
              force_send: true
            )
          end

          def send_work_card_created_notification(work_card)
            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.offers.work_card_created",
              event_class: Decidim::Volunteering::Offers::Admin::Offers::WorkCardCreatedEvent,
              resource: work_card,
              affected_users: [work_card.user],
              force_send: true
            )
          end

          def extra_log_attributes(user)
            {
              offer: {
                id: @offer.id,
                title: @offer.title
              },
              volunteer: {
                id: user.id,
                first_name: user.additional_data.first_name,
                last_name: user.additional_data.last_name,
              }
            }
          end
        end
      end
    end
  end
end
