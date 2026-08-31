# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Maps list filters to message form redirect params for bulk "send message".
        class BulkSendMessageRedirectParams
          def self.for_recruitment(filters:)
            new(filters).for_recruitment
          end

          def self.for_accepted_volunteers(filters:)
            new(filters).for_accepted_volunteers
          end

          def self.filters_applied?(filters)
            new(filters).filters_applied?
          end

          def initialize(filters)
            @filters = (filters || {}).to_h.with_indifferent_access
          end

          def for_recruitment
            compact_params(
              selection_mode: MessageForm::SELECTION_MODE_CRITERIA,
              application_statuses: compact_values(filters[:application_status]),
              position_ids: compact_values(filters[:offer_position]),
              tag_ids: compact_values(filters[:offer_tags])
            )
          end

          def for_accepted_volunteers
            compact_params(
              selection_mode: MessageForm::SELECTION_MODE_CRITERIA,
              application_statuses: ["accepted"],
              position_ids: compact_values(filters[:offer_position]),
              tag_ids: compact_values(filters[:offer_tags])
            )
          end

          def filters_applied?
            compact_values(filters[:application_status]).any? ||
              compact_values(filters[:offer_position]).any? ||
              compact_values(filters[:offer_tags]).any?
          end

          private

          attr_reader :filters

          def compact_values(value)
            Array(value).compact_blank
          end

          def compact_params(params)
            params.reject { |_key, value| value.blank? }
          end
        end
      end
    end
  end
end
