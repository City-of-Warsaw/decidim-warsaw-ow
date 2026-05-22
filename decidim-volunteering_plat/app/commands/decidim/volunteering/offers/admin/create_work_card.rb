module Decidim
  module Volunteering
    module Offers
      module Admin
        class CreateWorkCard < Decidim::Command
          def initialize(offer, user, current_user, offer_events)
            @offer = offer
            @user = user
            @current_user = current_user
            @offer_events = offer_events
          end

          def call
            return broadcast(:invalid) if @offer.blank? || @user.blank? || @current_user.blank?
            # Check if non-withdrawn work card exists
            return broadcast(:exists) if Decidim::Volunteering::WorkCard.not_withdrawn.exists?(decidim_volunteering_offer_id: @offer.id, decidim_user_id: @user.id)

            puts "offer_events: #{@offer_events.inspect}"
            @work_card = create_work_card!
            if @offer_events.any?
              @entries_from_offer_events = @offer_events.map do |offer_event|
                @attributes = {
                  event_name: offer_event.offer_event_block.title,
                  work_card_id: @work_card.id,
                  decidim_volunteering_offer_event_id: offer_event.offer_event_block.decidim_volunteering_offer_event_id,
                  start_date: offer_event.offer_event_block.start_at,
                  end_date: offer_event.offer_event_block.end_at,
                  hours: 0,
                  addition_method: "automatic"
                }
                Decidim.traceability.create!(Decidim::Volunteering::WorkCardEntry, current_user, @attributes, extra_log_attributes)
              end
            end

            send_work_card_created_notification(@work_card)

            broadcast(:ok, @work_card)
          end

          private

          def create_work_card!
            # Get next version number for this user and offer
            next_version = Decidim::Volunteering::WorkCard.next_version_for(@user.id, @offer.id)
            Decidim.traceability.create!(Decidim::Volunteering::WorkCard, current_user, attributes.merge(version: next_version), extra_log_attributes)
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
