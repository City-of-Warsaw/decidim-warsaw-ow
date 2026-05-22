module Decidim
  module Volunteering
    module Offers
      module Admin
        class DestroyWorkCardEntryBulk < Decidim::Command
          def initialize(work_card_ids)
            @work_card_ids = work_card_ids
          end

          def call
            @work_card_ids.each do |_work_card_id|
              @work_card_entry = Decidim::Volunteering::WorkCardEntry.find_by(work_card_id: _work_card_id)
              Decidim.traceability.perform_action!(:delete, @work_card_entry, current_user) do
                @work_card_entry.destroy!
              end
            end
            broadcast(:ok)
          end
        end
      end
    end
  end
end
