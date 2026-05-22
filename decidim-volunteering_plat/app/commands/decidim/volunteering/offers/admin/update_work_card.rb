module Decidim
  module Volunteering
    module Offers
      module Admin
        class UpdateWorkCard < Decidim::Command
          def initialize(work_card, form, status)
            @work_card = work_card
            @offer = work_card.offer
            @form = form
            @status = status
          end

          def call
            return broadcast(:invalid) if @form.invalid?

            @form_entry_ids = @form.work_card_entries_to_persist.map(&:id).compact
            @work_card.work_card_entries.where.not(id: @form_entry_ids).destroy_all

            @form.work_card_entries_to_persist.each do |entry|
              if entry.id.present?
                @work_card_entry = Decidim::Volunteering::WorkCardEntry.find(entry.id)
                @attributes = {
                  event_name: entry.event_name,
                  start_date: entry.start_date,
                  end_date: entry.end_date,
                  hours: entry.hours,
                  addition_method: "manual"
                }
                Decidim.traceability.update!(@work_card_entry, current_user, @attributes)
              else
                @attributes = {
                  event_name: entry.event_name,
                  work_card_id: @work_card.id,
                  start_date: entry.start_date || "",
                  end_date: entry.end_date || "",
                  hours: entry.hours,
                  addition_method: "manual"
                }
                Decidim.traceability.create!(
                  Decidim::Volunteering::WorkCardEntry,
                  current_user,
                  @attributes
                )
              end
            end

            @work_card.status = @status
            Decidim.traceability.update!(@work_card, current_user, { status: @status }, extra_log_attributes)

            # send_work_card_updated_notification(@work_card)

            broadcast(:ok, @work_card)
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
