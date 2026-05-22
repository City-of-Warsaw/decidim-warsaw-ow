# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class ModifyOfferModalForm < Decidim::Form

          attribute :reject_reason, String
          attribute :admin_note, String
          attribute :action_type, String

          validates :reject_reason, presence: true, unless: :removing_offer?

          private

          def removing_offer?
            action_type == 'remove'
          end
        end
      end
    end
  end
end
