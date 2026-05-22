module Decidim
  module Volunteering
    module Offers
      module Admin
        class DestroyAndCreateWorkCard < Decidim::Command
          def initialize(work_card, user, offer, current_user, offer_events)
            @work_card = work_card
            @user = user
            @offer = offer
            @current_user = current_user
            @offer_events = offer_events
          end

          def call
            return broadcast(:invalid) if @work_card.blank? || @user.blank? || @offer.blank? || @current_user.blank?

            # Mark the old work card as withdrawn instead of destroying it
            mark_work_card_as_withdrawn!(@work_card)
            # send_work_card_deleted_notification(@work_card)

            # Create new work card with incremented version
            @new_work_card = create_work_card!
            if @offer_events.any?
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
                Decidim.traceability.create!(Decidim::Volunteering::WorkCardEntry, current_user, @attributes, extra_log_attributes)
              end
            end
            send_work_card_created_notification(@new_work_card)

            broadcast(:ok, @new_work_card)
          end

          private

          def mark_work_card_as_withdrawn!(work_card)
            # Mark as withdrawn so it's hidden from user but kept in database for audit trail
            Decidim.traceability.update!(
              work_card,
              current_user,
              { withdrawn: true },
              extra_log_attributes
            )
          end

          def create_work_card!
            # Get the next version number for this user and offer
            next_version = Decidim::Volunteering::WorkCard.next_version_for(@user.id, @offer.id)
            
            Decidim.traceability.create!(
              Decidim::Volunteering::WorkCard,
              current_user,
              attributes.merge(version: next_version),
              extra_log_attributes
            )
          end

          def attributes
            {
              decidim_volunteering_offer_id: @offer.id,
              user: @user
            }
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

          def send_work_card_deleted_notification(work_card)
            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.offers.work_card_deleted",
              event_class: Decidim::Volunteering::Offers::Admin::Offers::WorkCardDeletedEvent,
              resource: work_card,
              affected_users: [work_card.user],
              force_send: true
            )
          end

          def extra_log_attributes
            {
              offer: {
                id: @offer.id,
                title: @offer.title
              },
              volunteer: {
                id: @user.id,
                first_name: @user.additional_data.first_name,
                last_name: @user.additional_data.last_name,
              }
            }
          end
        end
      end
    end
  end
end
