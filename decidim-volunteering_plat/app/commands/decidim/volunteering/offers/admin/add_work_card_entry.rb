module Decidim
  module Volunteering
    module Offers
      module Admin
        class AddWorkCardEntry < Decidim::Command
          def initialize(work_card_id)
            @work_card_id = work_card_id
          end

          def call
            Decidim.traceability.create!(
              Decidim::Volunteering::WorkCardEntry,
              current_user,
              attributes
            )

            broadcast(:ok)
          end

          def bulk_call
            @work_card_ids.each do |work_card_id|
              call(work_card_id)
            end
          end

          def attributes
            {
              event_name: "Nowy wpis",
              work_card_id: @work_card_id,
              start_date: Time.zone.now.change(sec: 0),
              end_date: Time.zone.now.change(sec: 0),
              hours: 0,
              addition_method: "manual"
            }
          end
        end
      end
    end
  end
end
