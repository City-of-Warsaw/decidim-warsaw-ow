module Decidim
  module Volunteering
    module Offers
      module Admin
        class DestroyWorkCardEntry < Decidim::Command
          def initialize(work_card_entry)
            @work_card_entry = work_card_entry
            @work_card = work_card_entry.work_card
            @offer = work_card.offer
          end

          def call
            Decidim.traceability.perform_action!(:delete, @work_card_entry, @current_user, extra_log_attributes)
            @work_card_entry.destroy!
            broadcast(:ok, @work_card_entry)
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
