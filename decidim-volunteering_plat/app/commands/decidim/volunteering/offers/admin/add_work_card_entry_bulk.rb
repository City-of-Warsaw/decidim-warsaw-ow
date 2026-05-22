module Decidim
  module Volunteering
    module Offers
      module Admin
        class AddWorkCardEntryBulk < Decidim::Command
          def initialize(work_card_ids, offer)
            @work_card_ids = work_card_ids
            @offer = offer
          end

          def call
            
            @work_card_ids.each do |_work_card_id|
              @attributes = {
                event_name: "Nowy wpis",
                work_card_id: _work_card_id,
                start_date: Time.zone.now.change(sec: 0),
                end_date: Time.zone.now.change(sec: 0),
                hours: 0,
                addition_method: "manual"
              }
              Decidim.traceability.create!(
                Decidim::Volunteering::WorkCardEntry,
                current_user,
                @attributes,
                extra_log_attributes
              )
            end

            broadcast(:ok)
          end

          def extra_log_attributes
            {
              offer: {
                id: @offer.id,
                title: @offer.title
              }
            }
          end
        end
      end
    end
  end
end
