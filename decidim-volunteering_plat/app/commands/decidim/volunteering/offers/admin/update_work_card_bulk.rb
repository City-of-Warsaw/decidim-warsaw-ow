module Decidim
  module Volunteering
    module Offers
      module Admin
        class UpdateWorkCardBulk < Decidim::Command
          def initialize(work_cards, form, offer, status)
            @work_cards = work_cards
            @offer = offer
            @form = form
            @status = status
          end

          def call
            return broadcast(:invalid) if @form.invalid?

            @work_cards.each do |_work_card|
              @form.work_card_entries_to_persist.each do |entry|
                @attributes = {
                  event_name: entry.event_name,
                  work_card_id: _work_card.id,
                  start_date: entry.start_date || "",
                  end_date: entry.end_date || "",
                  hours: entry.hours,
                  addition_method: "manual"
                }
                Decidim.traceability.create!(
                  Decidim::Volunteering::WorkCardEntry,
                  current_user,
                  @attributes,
                  extra_log_attributes(_work_card)
                )
              end
              Decidim.traceability.update!(_work_card, current_user, { status: @status }, extra_log_attributes(_work_card))
              # send_work_card_updated_notification(_work_card)
            end

            broadcast(:ok, @work_cards.first)
          end

          private

          def send_work_card_updated_notification(work_card)
            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.offers.work_card_updated",
              event_class: Decidim::Volunteering::Offers::Admin::Offers::WorkCardUpdatedEvent,
              resource: work_card,
              affected_users: [work_card.user],
              force_send: true
            )
          end

          def extra_log_attributes(work_card)
            {
              offer: {
                id: @offer.id,
                title: @offer.title
              },
              volunteer: {
                id: work_card.user.id,
                first_name: work_card.user.additional_data.first_name,
                last_name: work_card.user.additional_data.last_name,
              }
            }
          end
        end
      end
    end
  end
end
