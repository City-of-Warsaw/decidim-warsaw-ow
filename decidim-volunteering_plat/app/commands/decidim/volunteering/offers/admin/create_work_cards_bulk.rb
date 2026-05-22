module Decidim
  module Volunteering
    module Offers
      module Admin
        class CreateWorkCardsBulk < Decidim::Command
          def initialize(offer, users, current_user)
            @offer = offer
            @users = users
            @current_user = current_user
          end

          def call
            return broadcast(:invalid) if @offer.blank? || @users.blank? || @current_user.blank?
            # Check for non-withdrawn work cards
            return broadcast(:exists) if Decidim::Volunteering::WorkCard.not_withdrawn.exists?(decidim_volunteering_offer_id: @offer.id, decidim_user_id: @users.first.id)

            @work_cards = create_work_cards!
            broadcast(:ok, @work_cards)
          end

          private

          def create_work_cards!
            @users.each do |user|
              # Get next version number for this user and offer
              next_version = Decidim::Volunteering::WorkCard.next_version_for(user.id, @offer.id)
              @work_card = Decidim.traceability.create!(Decidim::Volunteering::WorkCard, current_user, attributes(user).merge(version: next_version), extra_log_attributes(user))
              send_work_card_created_notification(@work_card)
            end
          end

          def attributes(user)
            {
              decidim_volunteering_offer_id: @offer.id,
              user:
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
