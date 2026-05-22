# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        class EventSponsorshipForm < Decidim::Form

          include TranslatableAttributes

          attribute :deleted, Boolean, default: false

          translatable_attribute :title, String

          validates :title, translatable_presence: true, unless: :deleted

          def to_param
            return id if id.present?

            "event-extra-sponsorship-id"
          end
        end
      end
    end
  end
end
