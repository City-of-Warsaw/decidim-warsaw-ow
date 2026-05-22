module Decidim
  module Volunteering
    module Offers
      module Admin
        class DestroyWorkCard < Decidim::Command
          def initialize(work_card)
            @work_card = work_card
            @offer = work_card.offer
          end

          def call
            @offer = @work_card.offer
            @user = @work_card.user
            # send_work_card_deleted_notification(@offer, @user)
            
            # Soft delete: mark as withdrawn and draft instead of destroying
            # This keeps audit trail and version history intact
            Decidim.traceability.update!(
              @work_card,
              current_user,
              { withdrawn: true, status: 'draft' },
              extra_log_attributes
            )

            broadcast(:ok, @work_card)
          end

          private

          def send_work_card_deleted_notification(offer, user)
            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.offers.work_card_deleted",
              event_class: Decidim::Volunteering::Offers::Admin::Offers::WorkCardDeletedEvent,
              resource: offer,
              affected_users: [user],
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
                id: @work_card.user.id,
                first_name: @work_card.user.additional_data.first_name,
                last_name: @work_card.user.additional_data.last_name,
              }
            }
          end
        end
      end
    end
  end
end
