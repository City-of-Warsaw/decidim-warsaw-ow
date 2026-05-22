module Decidim
  module Volunteering
    module Offers
      module Admin
        class WorkCardForm < Decidim::Form
          attribute :work_card_entries, [WorkCardEntryForm]
          attribute :status, String, default: "draft"

          def work_card_entries_to_persist
            work_card_entries.reject(&:deleted)
          end
        end
      end
    end
  end
end
